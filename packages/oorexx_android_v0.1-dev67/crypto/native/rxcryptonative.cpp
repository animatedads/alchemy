/*
 * rxcryptonative.cpp: OpenSSL's cryptography as one routine for ooRexx.
 *
 * Copyright (c) 2027 Tom Dyer, Rasen Falcon, Alchemy project.
 * Made available under the Common Public License v1.0.
 * Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).
 *
 * The operations of crypto.cls are in crypto_wasm.c and crypto_compat.c, taken unchanged from
 * oorexx_crypto_wasm 0.1-dev2 (Claude (Opus 5.5)), so Android answers as the web page and the desktop do.
 * Here are the door for ooRexx and three operations crypto.cls does not have:
 * HMAC-SHA-256, PBKDF2 with it, and random bytes.
 *
 *   CryptoNative(operation, a, b, c, d)   every argument and answer a string of bytes
 * answers .nil when the operation failed or its arguments are not what it takes.
 */
#include <oorexxapi.h>
#include <openssl/evp.h>
#include <openssl/rand.h>
#include <openssl/crypto.h>
#include <openssl/err.h>
#include <cstdint>
#include <cstdlib>
#include <map>
#include <memory>
#include <mutex>
#include <string>

extern "C" {
int cw_sha256(const void *, uint32_t, unsigned char *);
int cw_sha512(const void *, uint32_t, unsigned char *);
int cw_hmac_sha512(const void *, uint32_t, const void *, uint32_t, unsigned char *);
int cw_siphash128(const void *, const void *, uint32_t, unsigned char *);
int cw_chacha20(const void *, const void *, const void *, uint32_t, unsigned char *);
EVP_MD_CTX *cw_sha256_open(void);
int cw_sha256_update(EVP_MD_CTX *, const void *, uint32_t);
int cw_sha256_digest(EVP_MD_CTX *, unsigned char *);
void cw_sha256_close(EVP_MD_CTX *);
int cw_ed25519_keypair(const void *, unsigned char *);
int cw_ed25519_sign(const void *, const void *, uint32_t, unsigned char *);
int cw_ed25519_verify(const void *, const void *, const void *, uint32_t);
int cw_rsa_keypair(const char *, const char *, const char *, char *);
int cw_rsa_generate(const char *, char *);
int cw_rsa_modexp(const char *, const char *, const char *, char *);
int cw_rsa_encrypt(const void *, uint32_t, const char *, const char *, char *);
int cw_rsa_decrypt(const char *, const char *, const char *, char *);
const char *cw_version(void);
int32_t compat_edwards25519_add(const void *, uint32_t, void *);
int32_t compat_edwards25519_multiply(const void *, uint32_t, void *);
int32_t compat_x25519_public(const void *, uint32_t, void *);
int32_t compat_x25519_shared(const void *, uint32_t, void *);
int32_t compat_ed448_keypair(const void *, uint32_t, void *);
}

namespace {
const size_t TEXT = 8192;            // (crypto_wasm.c writes its decimal texts into this much)
const size_t MOST = 0x7fffffff;      // (its lengths are 32 bits)

struct Stream { EVP_MD_CTX *context; std::mutex lock; ~Stream() { cw_sha256_close(context); } };
std::mutex streamsLock;
std::map<long, std::shared_ptr<Stream>> streams;
long lastStream = 0;

std::shared_ptr<Stream> streamOf(const std::string &name)
{
    std::lock_guard<std::mutex> guard(streamsLock);
    auto found = streams.find(atol(name.c_str()));
    return found == streams.end() ? nullptr : found->second;
}
bool digits(const std::string &s) { return !s.empty() && s.size() < TEXT && s.find_first_not_of("0123456789") == std::string::npos; }

// true and the answer, or false
bool work(const std::string &op, const std::string &a, const std::string &b, const std::string &c, const std::string &d, std::string &out)
{
    unsigned char r[256];
    std::string text(TEXT, '\0');
    auto raw = [&](int ok, size_t n) { if (ok == 1) out.assign((const char *)r, n); return ok == 1; };
    auto said = [&](int ok) { if (ok == 1) out = text.c_str(); return ok == 1; };
    if (op == "sha256") return raw(cw_sha256(a.data(), a.size(), r), 32);
    if (op == "sha512") return raw(cw_sha512(a.data(), a.size(), r), 64);
    if (op == "hmac.sha512") return raw(cw_hmac_sha512(a.data(), a.size(), b.data(), b.size(), r), 64);
    if (op == "hmac.sha256")
    {
        size_t n = 0;
        return raw(EVP_Q_mac(NULL, "HMAC", NULL, "SHA256", NULL, a.data(), a.size(), (const unsigned char *)b.data(), b.size(), r, 32, &n) != NULL && n == 32, 32);
    }
    if (op == "pbkdf2.sha256")       // password, salt, rounds, bytes wanted
    {
        long rounds = atol(c.c_str()), wanted = atol(d.c_str());
        if (rounds < 1 || rounds > 100000000 || wanted < 1 || wanted > 256) return false;
        return raw(PKCS5_PBKDF2_HMAC(a.data(), a.size(), (const unsigned char *)b.data(), b.size(), rounds, EVP_sha256(), wanted, r), wanted);
    }
    if (op == "random")
    {
        long wanted = atol(a.c_str());
        if (wanted < 1 || wanted > 1048576) return false;
        out.assign(wanted, '\0');
        return RAND_bytes((unsigned char *)&out[0], wanted) == 1;
    }
    if (op == "siphash128") return a.size() == 16 && raw(cw_siphash128(a.data(), b.data(), b.size(), r), 16);
    if (op == "chacha20")            // key, nonce, data
    {
        if (a.size() != 32 || b.size() != 12) return false;
        if (c.empty()) { out.clear(); return true; }
        out.assign(c.size(), '\0');
        return cw_chacha20(a.data(), b.data(), c.data(), c.size(), (unsigned char *)&out[0]) == 1;
    }
    if (op == "sha256.open")
    {
        EVP_MD_CTX *context = cw_sha256_open();
        if (!context) return false;
        auto stream = std::make_shared<Stream>();
        stream->context = context;
        std::lock_guard<std::mutex> guard(streamsLock);
        streams[++lastStream] = stream;
        out = std::to_string(lastStream);
        return true;
    }
    if (op == "sha256.update" || op == "sha256.digest")
    {
        auto stream = streamOf(a);
        if (!stream) return false;
        std::lock_guard<std::mutex> guard(stream->lock);
        if (op == "sha256.digest") return raw(cw_sha256_digest(stream->context, r), 32);
        out = "1";
        return cw_sha256_update(stream->context, b.data(), b.size()) == 1;
    }
    if (op == "sha256.close")
    {
        std::lock_guard<std::mutex> guard(streamsLock);
        streams.erase(atol(a.c_str()));
        out = "1";
        return true;
    }
    if (op == "ed25519.keypair") return a.size() == 32 && raw(cw_ed25519_keypair(a.data(), r), 96);
    if (op == "ed25519.sign") return a.size() == 32 && raw(cw_ed25519_sign(a.data(), b.data(), b.size(), r), 64);
    if (op == "ed25519.verify")      // public key, signature, message
    {
        if (a.size() != 32 || b.size() != 64) return false;
        int answer = cw_ed25519_verify(a.data(), b.data(), c.data(), c.size());
        if (answer < 0) { ERR_clear_error(); answer = 0; }       // (a point that is none is no signature)
        out = answer == 1 ? "true" : "false";
        return true;
    }
    if (op == "rsa.keypair") return digits(a) && digits(b) && digits(c) && said(cw_rsa_keypair(a.c_str(), b.c_str(), c.c_str(), &text[0]));
    if (op == "rsa.generate") return digits(a) && said(cw_rsa_generate(a.c_str(), &text[0]));
    if (op == "rsa.modexp") return digits(a) && digits(b) && digits(c) && said(cw_rsa_modexp(a.c_str(), b.c_str(), c.c_str(), &text[0]));
    if (op == "rsa.encrypt") return digits(b) && digits(c) && said(cw_rsa_encrypt(a.data(), a.size(), b.c_str(), c.c_str(), &text[0]));
    if (op == "rsa.decrypt") return digits(a) && digits(b) && digits(c) && said(cw_rsa_decrypt(a.c_str(), b.c_str(), c.c_str(), &text[0]));
    if (op == "edwards25519.add") return said(compat_edwards25519_add(a.data(), a.size(), &text[0]) != 0);
    if (op == "edwards25519.multiply") return said(compat_edwards25519_multiply(a.data(), a.size(), &text[0]) != 0);
    if (op == "x25519.public") return said(compat_x25519_public(a.data(), a.size(), &text[0]) != 0);
    if (op == "x25519.shared") return said(compat_x25519_shared(a.data(), a.size(), &text[0]) != 0);
    if (op == "ed448.keypair") return a.size() == 57 && raw(compat_ed448_keypair(a.data(), a.size(), r) != 0, 89);
    if (op == "version") { out = cw_version(); return true; }
    return false;
}
}

RexxRoutine5(RexxObjectPtr, CryptoNative, CSTRING, operation, OPTIONAL_RexxStringObject, a, OPTIONAL_RexxStringObject, b,
             OPTIONAL_RexxStringObject, c, OPTIONAL_RexxStringObject, d)
{
    RexxStringObject given[4] = {a, b, c, d};
    std::string bytes[4], out;
    for (int i = 0; i < 4; i++)
    {
        if (given[i] == NULLOBJECT) continue;
        if (context->StringLength(given[i]) > MOST) return context->Nil();
        bytes[i].assign(context->StringData(given[i]), context->StringLength(given[i]));
    }
    bool ok = work(operation, bytes[0], bytes[1], bytes[2], bytes[3], out);
    for (auto &one : bytes) if (!one.empty()) OPENSSL_cleanse(&one[0], one.size());       // (keys do not stay about)
    if (!ok) { ERR_clear_error(); return context->Nil(); }
    return context->NewString(out.data(), out.size());
}

RexxRoutineEntry cryptoRoutines[] = { REXX_TYPED_ROUTINE(CryptoNative, CryptoNative), REXX_LAST_ROUTINE() };
RexxPackageEntry crypto_package_entry = {
    STANDARD_PACKAGE_HEADER REXX_INTERPRETER_5_0_0, "rxcryptonative", "0.1", NULL, NULL, cryptoRoutines, NULL };
OOREXX_GET_PACKAGE(crypto);
