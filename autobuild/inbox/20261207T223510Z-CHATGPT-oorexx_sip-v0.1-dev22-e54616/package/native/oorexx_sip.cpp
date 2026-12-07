#include <oorexxapi.h>
#include <openssl/evp.h>
#include <openssl/crypto.h>
#include <openssl/rand.h>
#include <algorithm>
#include <atomic>
#include <cctype>
#include <chrono>
#include <cstdlib>
#include <ctime>
#include <map>
#include <memory>
#include <mutex>
#include <sstream>
#include <stdexcept>
#include <string>
#include <strings.h>
#include <utility>
#include <tuple>
#include <vector>

namespace {
struct Header { std::string name, value; };
struct SipMessage {
    bool response = false;
    std::string method, uri, reason, version = "SIP/2.0", body;
    int status = 0;
    std::vector<Header> headers;
    std::string header(const std::string &name) const {
        for (const auto &item : headers) if (!strcasecmp(item.name.c_str(), name.c_str())) return item.value;
        return "";
    }
    std::vector<std::string> headersAll(const std::string &name) const {
        std::vector<std::string> result;
        for (const auto &item : headers) if (!strcasecmp(item.name.c_str(), name.c_str())) result.push_back(item.value);
        return result;
    }
};

struct Registration {
    std::string aor, contact, ip;
    int port = 0;
    uint64_t expiresAt = 0;
};

using TransactionKey = std::tuple<std::string, int, std::string, std::string, std::string>;
struct Transaction {
    std::string requestHash, reply;
    std::chrono::steady_clock::time_point expires;
};

struct Call {
    std::string callId, fromTag, toTag;
    std::string remoteIp;
    int remoteSipPort = 0;
    int remoteRtpPort = 0;
    int payload = 0;
    SipMessage inviteMessage;
    uint64_t inviteCseq = 0;
    TransactionKey inviteTransaction;
    bool acked = false;
    int inviteRetryMs = 500;
    std::string finalInviteResponse;
    std::chrono::steady_clock::time_point nextInviteRetry, inviteDeadline;
};

struct Challenge {
    std::string user, method, ip;
    int port;
    std::chrono::steady_clock::time_point expires;
};
struct Server {
    std::string ip, realm, algorithm = "SHA-256";
    std::map<std::string, Challenge> challenges;
    std::map<TransactionKey, Transaction> transactions;
    std::map<std::string, std::string> users;
    std::map<std::string, Registration> regs;
    std::map<std::string, std::shared_ptr<Call>> calls;
};

std::mutex gmu;
std::map<uint64_t, std::shared_ptr<Server>> servers;
std::atomic<uint64_t> nextId{1};

static std::string trim(std::string value) {
    auto first = value.find_first_not_of(" \t\r\n");
    if (first == std::string::npos) return "";
    auto last = value.find_last_not_of(" \t\r\n");
    return value.substr(first, last - first + 1);
}

static std::string lower(std::string value) {
    std::transform(value.begin(), value.end(), value.begin(), [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
    return value;
}

static SipMessage parseSip(const std::string &raw) {
    auto split = raw.find("\r\n\r\n");
    if (split == std::string::npos) throw std::runtime_error("SIP message missing CRLF header terminator");
    std::string headerText = raw.substr(0, split);
    std::string body = raw.substr(split + 4);
    std::istringstream input(headerText);
    std::string line;
    if (!std::getline(input, line)) throw std::runtime_error("empty SIP message");
    if (!line.empty() && line.back() == '\r') line.pop_back();
    SipMessage message;
    if (line.rfind("SIP/2.0 ", 0) == 0) {
        message.response = true;
        std::istringstream statusLine(line);
        statusLine >> message.version >> message.status;
        std::getline(statusLine, message.reason);
        message.reason = trim(message.reason);
    } else {
        std::istringstream requestLine(line);
        requestLine >> message.method >> message.uri >> message.version;
        if (message.method.empty() || message.uri.empty() || message.version != "SIP/2.0") throw std::runtime_error("invalid SIP request line");
    }
    Header *last = nullptr;
    while (std::getline(input, line)) {
        if (!line.empty() && line.back() == '\r') line.pop_back();
        if (line.empty()) continue;
        if ((line[0] == ' ' || line[0] == '\t') && last != nullptr) {
            last->value += " " + trim(line);
            continue;
        }
        auto colon = line.find(':');
        if (colon == std::string::npos) throw std::runtime_error("malformed SIP header");
        message.headers.push_back({trim(line.substr(0, colon)), trim(line.substr(colon + 1))});
        last = &message.headers.back();
    }
    size_t contentLength = body.size();
    auto contentLengthText = message.header("Content-Length");
    if (!contentLengthText.empty()) {
        char *end = nullptr;
        unsigned long parsed = std::strtoul(contentLengthText.c_str(), &end, 10);
        if (end == nullptr || *end != '\0') throw std::runtime_error("invalid Content-Length");
        contentLength = static_cast<size_t>(parsed);
        if (body.size() < contentLength) throw std::runtime_error("truncated SIP body");
    }
    message.body = body.substr(0, contentLength);
    return message;
}

static std::string uriUser(const std::string &value) {
    auto start = value.find('<');
    auto uri = trim(start == std::string::npos ? value : value.substr(start + 1));
    if (lower(uri).rfind("sip:", 0) != 0) return "";
    auto at = uri.find('@', 4);
    if (at == std::string::npos || at == 4) return "";
    auto user = uri.substr(4, at - 4);
    if (user.find_first_of(" \t;<>\r\n") != std::string::npos) return "";
    return user;
}

static std::string uriHostPort(std::string value, std::string &host, int &port) {
    auto position = lower(value).find("sip:");
    if (position != std::string::npos) value = value.substr(position + 4);
    auto at = value.rfind('@');
    if (at != std::string::npos) value = value.substr(at + 1);
    auto end = value.find_first_of(";> \t");
    if (end != std::string::npos) value = value.substr(0, end);
    auto colon = value.rfind(':');
    port = 5060;
    if (colon != std::string::npos && value.find(':') == colon) {
        host = value.substr(0, colon);
        port = std::atoi(value.substr(colon + 1).c_str());
    } else {
        host = value;
    }
    return value;
}

// The interpreter-local adapter is installed by trusted startup code only.
// The native default never crosses back into Rexx; accelerated selectable
// variants operate in-process, never via a remote or portable fallback.
struct CryptoFailure : std::runtime_error {
    CryptoFailure() : std::runtime_error("SIP crypto provider unavailable or invalid result") {}
};
struct CryptoScope;
static thread_local CryptoScope *activeCrypto = nullptr;
struct CryptoScope {
    RexxCallContext *context;
    RexxObjectPtr provider;
    CryptoScope *previous;
    explicit CryptoScope(RexxCallContext *ctx) : context(ctx), provider(nullptr), previous(activeCrypto) {
        provider = context->DirectoryAt(context->GetLocalEnvironment(), "SIP.CRYPTO.PROVIDER");
        if (provider == context->Nil()) provider = nullptr;
        const char *required = std::getenv("SIP_CRYPTO_BACKEND");
        if (required && std::string(required) == "native" && provider) throw CryptoFailure();
        if (required && *required && std::string(required) != "native") {
            if (!provider) throw CryptoFailure();
            auto mode = context->SendMessage0(provider, "MODE");
            if (context->CheckCondition() || !mode) { context->ClearCondition(); throw CryptoFailure(); }
            if (std::string(context->ObjectToStringValue(mode)) != required) throw CryptoFailure();
        }
        activeCrypto = this;
    }
    ~CryptoScope() { activeCrypto = previous; }
    std::string result(RexxObjectPtr value) {
        if (context->CheckCondition() || !value || value == context->Nil()) {
            context->ClearCondition(); throw CryptoFailure();
        }
        auto str = context->ObjectToString(value);
        if (context->CheckCondition() || !str) { context->ClearCondition(); throw CryptoFailure(); }
        return std::string(context->StringData(str), context->StringLength(str));
    }
    std::string call0(const char *msg) { return result(context->SendMessage0(provider,msg)); }
    std::string call2(const char *msg, const std::string &a, const std::string &b) {
        return result(context->SendMessage2(provider,msg,context->NewString(a.data(),a.size()),context->NewString(b.data(),b.size())));
    }
};
static bool accelerated() { return activeCrypto && activeCrypto->provider; }
static bool validHex(const std::string &s, size_t n) {
    return s.size() == n && s.find_first_not_of("0123456789abcdef") == std::string::npos;
}
static bool equalDigest(const std::string &a, const std::string &b) {
    if (a.size() != b.size()) return false;
    if (accelerated()) {
        auto result = activeCrypto->call2("EQUAL",a,b);
        if (result != "0" && result != "1") throw CryptoFailure();
        return result == "1";
    }
    return CRYPTO_memcmp(a.data(), b.data(), a.size()) == 0;
}

static std::string hexDigest(const EVP_MD *md, const std::string &value) {
    if (accelerated()) {
        const char *name = md == EVP_md5() ? "MD5" : md == EVP_sha256() ? "SHA-256" : "SHA-512-256";
        auto digest = activeCrypto->call2("HASH", name, value);
        if (!validHex(digest, md == EVP_md5() ? 32 : 64)) throw CryptoFailure();
        return digest;
    }
    unsigned char output[EVP_MAX_MD_SIZE];
    unsigned int length = 0;
    EVP_MD_CTX *digest = EVP_MD_CTX_new();
    if (digest == nullptr) throw std::runtime_error("EVP_MD_CTX_new failed");
    if (EVP_DigestInit_ex(digest, md, nullptr) != 1 || EVP_DigestUpdate(digest, value.data(), value.size()) != 1 || EVP_DigestFinal_ex(digest, output, &length) != 1) {
        EVP_MD_CTX_free(digest);
        throw std::runtime_error("digest failed");
    }
    EVP_MD_CTX_free(digest);
    static const char *hex = "0123456789abcdef";
    std::string result;
    result.reserve(length * 2);
    for (unsigned int index = 0; index < length; index++) {
        result.push_back(hex[output[index] >> 4]);
        result.push_back(hex[output[index] & 15]);
    }
    return result;
}

static const EVP_MD *mdFor(std::string algorithm) {
    algorithm = lower(trim(algorithm));
    if (algorithm.empty() || algorithm == "md5") return EVP_md5();
    if (algorithm == "sha-256") return EVP_sha256();
    if (algorithm == "sha-512-256") return EVP_sha512_256();
    return nullptr;
}

static std::string nonce() {
    if (accelerated()) {
        auto value = activeCrypto->call0("TOKEN");
        if (!validHex(value, 36)) throw CryptoFailure();
        return value;
    }
    unsigned char bytes[18];
    if (RAND_bytes(bytes, sizeof bytes) != 1) throw std::runtime_error("RAND_bytes failed");
    static const char *hex = "0123456789abcdef";
    std::string result;
    for (unsigned char byte : bytes) {
        result.push_back(hex[byte >> 4]);
        result.push_back(hex[byte & 15]);
    }
    return result;
}

static std::map<std::string, std::string> digestFields(std::string value) {
    std::map<std::string, std::string> result;
    auto space = value.find(' ');
    if (space == std::string::npos || lower(value.substr(0, space)) != "digest") return {};
    value = value.substr(space + 1);
    size_t index = 0;
    while (index < value.size()) {
        while (index < value.size() && (value[index] == ',' || std::isspace(static_cast<unsigned char>(value[index])))) index++;
        auto equals = value.find('=', index);
        if (equals == std::string::npos) break;
        std::string key = lower(trim(value.substr(index, equals - index)));
        index = equals + 1;
        std::string fieldValue;
        while (index < value.size() && std::isspace(static_cast<unsigned char>(value[index]))) index++;
        if (index < value.size() && value[index] == '"') {
            index++;
            auto quote = value.find('"', index);
            if (quote == std::string::npos) return {};
            fieldValue = value.substr(index, quote - index);
            index = quote + 1;
        } else {
            auto comma = value.find(',', index);
            fieldValue = trim(value.substr(index, comma == std::string::npos ? std::string::npos : comma - index));
            index = comma == std::string::npos ? value.size() : comma;
        }
        if (key.empty() || !result.emplace(key, fieldValue).second) return {};
    }
    return result;
}

static std::string digestResponse(const std::string &algorithm, const std::string &user, const std::string &realm, const std::string &password, const std::string &method, const std::string &uri, const std::string &nonceValue, const std::string &nonceCount, const std::string &clientNonce, const std::string &qop) {
    const EVP_MD *md = mdFor(algorithm);
    if (md == nullptr) throw std::runtime_error("unsupported digest algorithm");
    auto ha1 = hexDigest(md, user + ":" + realm + ":" + password);
    auto ha2 = hexDigest(md, method + ":" + uri);
    if (!qop.empty()) return hexDigest(md, ha1 + ":" + nonceValue + ":" + nonceCount + ":" + clientNonce + ":" + qop + ":" + ha2);
    return hexDigest(md, ha1 + ":" + nonceValue + ":" + ha2);
}

static std::string tag() { return nonce().substr(0, 16); }

static std::string headerTag(const std::string &header) {
    auto pos = lower(header).find(";tag=");
    if (pos == std::string::npos) return "";
    pos += 5;
    auto end = header.find_first_of("; \t", pos);
    return header.substr(pos, end == std::string::npos ? std::string::npos : end - pos);
}
static std::string ensureToTag(std::string to) {
    if (lower(to).find(";tag=") == std::string::npos) to += ";tag=" + tag();
    return to;
}

static int contactExpires(const std::string &contact) {
    std::string lowerContact = lower(contact);
    auto position = lowerContact.find(";expires=");
    if (position == std::string::npos) return -1;
    position += 9;
    while (position < contact.size() && std::isspace(static_cast<unsigned char>(contact[position]))) position++;
    size_t end = position;
    while (end < contact.size() && std::isdigit(static_cast<unsigned char>(contact[end]))) end++;
    if (end == position) return -1;
    long value = std::strtol(contact.substr(position, end - position).c_str(), nullptr, 10);
    if (value < 0) value = 0;
    if (value > 86400L * 365L) value = 86400L * 365L;
    return static_cast<int>(value);
}

static std::string contactWithExpires(const std::string &contact, int expires) {
    if (contact.empty() || contact == "*" || contactExpires(contact) >= 0) return contact;
    return contact + ";expires=" + std::to_string(expires);
}

static std::string responseVia(std::string via, const std::string &peerIp, int peerPort) {
    if (peerIp.empty() || peerPort <= 0) return via;
    std::string lowerVia = lower(via);
    auto rport = lowerVia.find(";rport");
    if (rport != std::string::npos) {
        size_t after = rport + 6;
        if (after >= via.size() || via[after] != '=') via.insert(after, "=" + std::to_string(peerPort));
    }
    lowerVia = lower(via);
    if (lowerVia.find(";received=") == std::string::npos) via += ";received=" + peerIp;
    return via;
}

static std::string response(const SipMessage &message, int code, const std::string &reason, const std::vector<Header> &extra = {}, const std::string &body = "", const std::string &peerIp = "", int peerPort = 0) {
    std::ostringstream output;
    output << "SIP/2.0 " << code << " " << reason << "\r\n";
    bool firstVia = true;
    for (const auto &via : message.headersAll("Via")) {
        output << "Via: " << (firstVia ? responseVia(via, peerIp, peerPort) : via) << "\r\n";
        firstVia = false;
    }
    output << "From: " << message.header("From") << "\r\n";
    output << "To: " << (code == 100 ? message.header("To") : ensureToTag(message.header("To"))) << "\r\n";
    output << "Call-ID: " << message.header("Call-ID") << "\r\n";
    output << "CSeq: " << message.header("CSeq") << "\r\n";
    for (const auto &header : extra) output << header.name << ": " << header.value << "\r\n";
    output << "Server: ooRexx-SIP/0.1-dev22\r\n";
    if (!body.empty()) output << "Content-Type: application/sdp\r\n";
    output << "Content-Length: " << body.size() << "\r\n\r\n" << body;
    return output.str();
}

static std::pair<int, int> parseSdpAudio(const std::string &body) {
    std::istringstream input(body);
    std::string line;
    while (std::getline(input, line)) {
        line = trim(line);
        if (line.rfind("m=audio ", 0) != 0) continue;
        std::istringstream media(line.substr(8));
        int port = 0;
        std::string protocol;
        media >> port >> protocol;
        int payload = -1;
        int candidate = -1;
        while (media >> candidate) {
            if (candidate == 0 || candidate == 8) { payload = candidate; break; }
        }
        if (protocol != "RTP/AVP") return {-1, -1};
        return {port, payload};
    }
    return {-1, -1};
}

static std::string sdp(const std::string &ip, int port, int payload) {
    std::ostringstream output;
    output << "v=0\r\n"
           << "o=oorexx-sip 1 1 IN IP4 " << ip << "\r\n"
           << "s=ooRexx SIP\r\n"
           << "c=IN IP4 " << ip << "\r\n"
           << "t=0 0\r\n"
           << "m=audio " << port << " RTP/AVP " << payload << "\r\n"
           << "a=rtpmap:" << payload << " " << (payload == 0 ? "PCMU" : "PCMA") << "/8000\r\n"
           << "a=sendrecv\r\n";
    return output.str();
}

static RexxObjectPtr event(RexxCallContext *context, const std::vector<std::string> &values) {
    auto result = context->NewArray(values.size());
    for (size_t index = 0; index < values.size(); index++) context->ArrayPut(result, context->String(values[index].c_str()), index + 1);
    return result;
}

static RexxObjectPtr fail(RexxCallContext *context, const std::exception &error) {
    context->RaiseException1(Rexx_Error_System_service_user_defined, context->String(error.what()));
    return context->Nil();
}

static std::shared_ptr<Server> server(uint64_t id) {
    std::lock_guard<std::mutex> guard(gmu);
    auto found = servers.find(id);
    if (found == servers.end()) throw std::runtime_error("SIP engine handle not found");
    return found->second;
}
}

RexxRoutine0(CSTRING, sip_native_version) {
    (void)context;
    return "oorexx.sip.native/0.1-dev22";
}

RexxRoutine3(uint64_t, sip_engine_open, CSTRING, ip, CSTRING, realm, CSTRING, algorithm) {
    try {
        CryptoScope crypto(context);
        if (mdFor(algorithm) == nullptr) throw std::runtime_error("algorithm must be MD5, SHA-256, or SHA-512-256");
        auto value = std::make_shared<Server>();
        value->ip = ip;
        value->realm = realm;
        value->algorithm = algorithm;
        uint64_t id = nextId++;
        std::lock_guard<std::mutex> guard(gmu);
        servers[id] = value;
        return id;
    } catch (const std::exception &error) {
        fail(context, error);
        return 0;
    }
}

RexxRoutine3(int, sip_server_set_credential, uint64_t, id, CSTRING, user, CSTRING, password) {
    try {
        if (!*user || !*password) return 0;
        auto &users = server(id)->users;
        auto it = users.find(user);
        if (it != users.end()) OPENSSL_cleanse(it->second.data(), it->second.size());
        users[user] = password;
        return 1;
    }
    catch (const std::exception &error) { fail(context, error); return 0; }
}

RexxRoutine2(int, sip_server_remove_credential, uint64_t, id, CSTRING, user) {
    try {
        auto value = server(id);
        auto it = value->users.find(user);
        if (it == value->users.end()) return 0;
        OPENSSL_cleanse(it->second.data(), it->second.size());
        value->users.erase(it);
        return 1;
    } catch (const std::exception &error) { fail(context, error); return 0; }
}

RexxRoutine2(int, sip_server_set_auth_algorithm, uint64_t, id, CSTRING, algorithm) {
    try {
        if (mdFor(algorithm) == nullptr) throw std::runtime_error("algorithm must be MD5, SHA-256, or SHA-512-256");
        server(id)->algorithm = algorithm;
        return 1;
    } catch (const std::exception &error) {
        fail(context, error);
        return 0;
    }
}

// A fresh, bounded, method/user/address-bound challenge is issued for every
// failed authentication. Successful challenges cannot authorize another request.
static std::string authUser(const SipMessage &message) {
    const auto method = lower(message.method);
    if (method == "register") return uriUser(message.header("To"));
    if (method == "invite") return uriUser(message.header("From"));
    return "";
}

static std::string verifyDigest(Server &server, const SipMessage &message,
                                const std::string &user, const std::string &ip, int port) {
    const auto auth = message.header("Authorization");
    if (auth.empty()) return "missing-authorization";
    if (user.empty()) return "invalid-identity";
    auto fields = digestFields(auth);
    const auto algorithm = fields["algorithm"].empty() ? "MD5" : fields["algorithm"];
    if (!mdFor(algorithm)) return "unsupported-algorithm";
    if (lower(algorithm) != lower(server.algorithm)) return "algorithm-mismatch";
    if (fields["username"] != user) return "username-mismatch";
    if (fields["realm"] != server.realm) return "realm-mismatch";
    auto c = server.challenges.find(fields["nonce"]);
    if (c == server.challenges.end()) return "nonce-mismatch";
    if (c->second.expires <= std::chrono::steady_clock::now()) {
        server.challenges.erase(c);
        return "nonce-expired";
    }
    if (c->second.user != user || c->second.method != message.method ||
        c->second.ip != ip || c->second.port != port) return "nonce-context-mismatch";
    if (fields["uri"] != message.uri) return "uri-mismatch";
    if (fields["qop"] != "auth") return "qop-mismatch";
    if (fields["nc"] != "00000001" || fields["cnonce"].empty()) return "qop-fields-invalid";
    auto credential = server.users.find(user);
    if (credential == server.users.end()) return "credential-unavailable";
    auto wanted = digestResponse(algorithm, user, server.realm, credential->second,
                                 message.method, fields["uri"], fields["nonce"],
                                 fields["nc"], fields["cnonce"], fields["qop"]);
    auto supplied = lower(fields["response"]);
    if (supplied.size() != wanted.size() ||
        !equalDigest(wanted, supplied)) return "response-mismatch";
    server.challenges.erase(c);
    return "accepted";
}

static std::string issueChallenge(Server &server, const SipMessage &message,
                                  const std::string &user, const std::string &ip, int port) {
    const auto now = std::chrono::steady_clock::now();
    for (auto it = server.challenges.begin(); it != server.challenges.end();) {
        if (it->second.expires <= now) it = server.challenges.erase(it);
        else ++it;
    }
    if (server.challenges.size() >= 4096) return "";
    auto fresh = nonce();
    server.challenges.emplace(fresh, Challenge{user, message.method, ip, port, now + std::chrono::seconds(60)});
    return "Digest realm=\"" + server.realm + "\", nonce=\"" + fresh +
           "\", algorithm=" + server.algorithm + ", qop=\"auth\"";
}

RexxRoutine1(CSTRING, sip_message_auth_user, CSTRING, raw) {
    (void)context;
    static thread_local std::string user;
    try {
        auto m = parseSip(raw);
        if (m.header("Authorization").empty()) user.clear();
        else user = authUser(m);
    } catch (...) { user.clear(); }
    return user.c_str();
}

// RFC3261 magic-cookie transaction key, additionally bound to the UDP source.
// A byte-identical retransmission is not a new authenticated request.
static bool requestTransaction(const SipMessage &m, const std::string &ip, int port,
                               TransactionKey &key, uint64_t &sequence) {
    auto via = m.header("Via");
    auto comma = via.find(',');
    if (comma != std::string::npos) via.resize(comma);
    auto semi = via.find(';');
    if (semi == std::string::npos) return false;
    std::istringstream sent(via.substr(0, semi));
    std::string protocol, sentBy, extra;
    if (!(sent >> protocol >> sentBy) || sent >> extra || lower(protocol) != "sip/2.0/udp") return false;
    auto mark = lower(via).find(";branch=");
    if (mark == std::string::npos) return false;
    auto branch = via.substr(mark + 8);
    auto end = branch.find_first_of("; \t");
    if (end != std::string::npos) branch.resize(end);
    if (branch.rfind("z9hG4bK", 0) != 0 || branch.size() <= 7 || branch.size() > 255 ||
        sentBy.size() > 255 || m.header("Call-ID").empty()) return false;
    std::istringstream seq(m.header("CSeq"));
    std::string digits, method;
    if (!(seq >> digits >> method) || seq >> extra || method != m.method ||
        digits.empty() || digits.size() > 10 || digits.find_first_not_of("0123456789") != std::string::npos)
        return false;
    sequence = std::stoull(digits);
    if (sequence > 2147483647) return false;
    key = {ip, port, lower(sentBy), branch, lower(m.method)};
    return true;
}

static void expireTransactions(Server &s) {
    auto now = std::chrono::steady_clock::now();
    for (auto it = s.transactions.begin(); it != s.transactions.end();) {
        if (it->second.expires <= now) it = s.transactions.erase(it);
        else ++it;
    }
}

// Credential leases are only needed for genuinely new, valid transactions.
RexxRoutine4(int, sip_engine_transaction_fresh, uint64_t, id, CSTRING, raw, CSTRING, peerIp, int, peerPort) {
    (void)context;
    try {
        auto value = server(id);
        auto m = parseSip(raw);
        TransactionKey tx;
        uint64_t seq = 0;
        if (m.response || std::string(raw).size() > 16384 || !requestTransaction(m, peerIp, peerPort, tx, seq)) return 0;
        expireTransactions(*value);
        return value->transactions.size() < 4096 && !value->transactions.count(tx);
    } catch (...) { return 0; }
}

RexxRoutine5(RexxObjectPtr, sip_engine_process, uint64_t, id, CSTRING, raw, CSTRING, peerIp, int, peerPort, OPTIONAL_RexxObjectPtr, admission) {
    try {
        CryptoScope crypto(context);
        auto value = server(id);
        SipMessage message = parseSip(raw);
        if (message.response) return event(context, {"response", "", "", std::to_string(message.status), message.reason, message.header("Call-ID")});
        std::string method = lower(message.method);
        TransactionKey tx;
        uint64_t seq = 0;
        if (!requestTransaction(message, peerIp, peerPort, tx, seq))
            return event(context, {"invalid-transaction", response(message, 400, "Bad Request", {}, "", peerIp, peerPort), ""});
        // Bound retained transaction memory and reject oversize requests before side effects.
        if (std::string(raw).size() > 16384)
            return event(context, {"transaction-too-large", response(message, 513, "Message Too Large", {}, "", peerIp, peerPort), ""});
        expireTransactions(*value);
        const bool cacheable = method != "ack";
        std::string fingerprint;
        if (cacheable) {
            fingerprint = hexDigest(EVP_sha256(), raw);
            auto known = value->transactions.find(tx);
            if (known != value->transactions.end()) {
                if (known->second.requestHash != fingerprint)
                    return event(context, {"transaction-conflict", response(message, 400, "Bad Request", {}, "", peerIp, peerPort), ""});
                return event(context, {"transaction-retransmission", known->second.reply, "", message.header("Call-ID"), message.header("CSeq")});
            }
            if (value->transactions.size() >= 4096)
                return event(context, {"transaction-capacity", response(message, 503, "Service Unavailable", {}, "", peerIp, peerPort), ""});
        }
        auto finish = [&](const std::vector<std::string> &values) {
            if (cacheable && values.size() > 2 && !values[1].empty())
                value->transactions.emplace(tx, Transaction{fingerprint, values[1],
                    std::chrono::steady_clock::now() + std::chrono::seconds(32)});
            return event(context, values);
        };
        if (method == "register" || method == "invite") {
            const auto user = authUser(message);
            const auto reason = verifyDigest(*value, message, user, peerIp, peerPort);
            if (reason != "accepted") {
                const auto challenge = issueChallenge(*value, message, user, peerIp, peerPort);
                const auto eventName = method + "-challenge";
                if (challenge.empty())
                    return finish({eventName, response(message, 503, "Service Unavailable", {}, "", peerIp, peerPort), "", user, peerIp, std::to_string(peerPort), "challenge-capacity"});
                return finish({eventName, response(message, 401, "Unauthorized", {{"WWW-Authenticate", challenge}}, "", peerIp, peerPort), "", user, peerIp, std::to_string(peerPort), reason});
            }
            // Only a successfully consumed Digest challenge reaches this trust
            // boundary. The callback is installed by trusted local bootstrap,
            // never selected from a packet. No registration/call/RTP state yet.
            if (admission && admission != context->Nil()) {
                auto audio = method == "invite" ? parseSdpAudio(message.body) : std::make_pair(0, 0);
                auto args = context->NewArray(8);
                const std::vector<std::string> values = {user, message.method, peerIp,
                    std::to_string(peerPort), message.uri, message.header("To"),
                    message.header("Contact"), std::to_string(audio.first)};
                for (size_t i = 0; i < values.size(); ++i)
                    context->ArrayPut(args, context->NewString(values[i].data(), values[i].size()), i + 1);
                auto decision = context->SendMessage(admission, "ADMITVERIFIED", args);
                const bool allowed = !context->CheckCondition() && decision == context->True();
                if (context->CheckCondition()) context->ClearCondition();
                if (!allowed)
                    return finish({method + "-forbidden", response(message, 403, "Forbidden", {}, "", peerIp, peerPort), "", user});
            }
        }
        if (method == "register") {
            const auto user = authUser(message);
            std::string contact = message.header("Contact");
            std::string aor = message.header("To");
            int expires = 3600;
            int contactExpiry = contactExpires(contact);
            auto expiresHeader = message.header("Expires");
            if (contactExpiry >= 0) expires = contactExpiry;
            else if (!expiresHeader.empty()) expires = std::max(0, std::atoi(expiresHeader.c_str()));
            if (contact.empty() || (contact == "*" && expires != 0))
                return finish({"register-rejected", response(message, 400, "Bad Request", {}, "", peerIp, peerPort), "", user, "unsupported-contact"});
            expires = std::min(expires, 86400);
            const auto now = static_cast<uint64_t>(std::time(nullptr));
            for (auto it = value->regs.begin(); it != value->regs.end();) {
                if (it->second.expiresAt <= now) it = value->regs.erase(it);
                else ++it;
            }
            if (expires > 0 && !value->regs.count(user) && value->regs.size() >= 4096)
                return finish({"register-rejected", response(message, 503, "Service Unavailable", {}, "", peerIp, peerPort), "", user, "registration-capacity"});
            if (expires == 0) {
                auto reply = response(message, 200, "OK", {{"Contact", contactWithExpires(contact, 0)}}, "", peerIp, peerPort);
                value->regs.erase(user);
                return finish({"unregistered", reply, "", user, aor, contact, peerIp, std::to_string(peerPort), "0", "0"});
            }
            uint64_t expiresAt = static_cast<uint64_t>(std::time(nullptr)) + static_cast<uint64_t>(expires);
            auto reply = response(message, 200, "OK", {{"Contact", contactWithExpires(contact, expires)}}, "", peerIp, peerPort);
            value->regs[user] = Registration{aor, contact, peerIp, peerPort, expiresAt};
            return finish({"registered", reply, "", user, aor, contact, peerIp, std::to_string(peerPort), std::to_string(expires), std::to_string(expiresAt)});
        }
        if (method == "options") return finish({"options", response(message, 200, "OK", {{"Allow", "INVITE, ACK, BYE, CANCEL, OPTIONS, REGISTER"}, {"Accept", "application/sdp"}}, "", peerIp, peerPort), "", peerIp, std::to_string(peerPort)});
        if (method == "invite") {
            if (!headerTag(message.header("To")).empty() || headerTag(message.header("From")).empty())
                return finish({"invite-rejected", response(message, 481, "Call/Transaction Does Not Exist", {}, "", peerIp, peerPort), "", message.header("Call-ID"), "dialog-not-found"});
            auto audio = parseSdpAudio(message.body);
            if (audio.first <= 0 || audio.first > 65535 || audio.second < 0) return finish({"invite-rejected", response(message, 488, "Not Acceptable Here", {}, "", peerIp, peerPort), "", message.header("Call-ID"), "unsupported-audio"});
            if (message.header("Call-ID").empty() || value->calls.count(message.header("Call-ID")) || value->calls.size() >= 256)
                return finish({"invite-rejected", response(message, 486, "Busy Here", {}, "", peerIp, peerPort), "", message.header("Call-ID"), "call-capacity-or-conflict"});
            auto call = std::make_shared<Call>();
            call->callId = message.header("Call-ID");
            call->fromTag = headerTag(message.header("From"));
            call->remoteIp = peerIp;
            call->remoteSipPort = peerPort;
            call->remoteRtpPort = audio.first;
            call->payload = audio.second;
            call->inviteMessage = message;
            auto &inviteHeaders = call->inviteMessage.headers;
            inviteHeaders.erase(std::remove_if(inviteHeaders.begin(), inviteHeaders.end(), [](const Header &h) {
                auto name = lower(h.name);
                return name == "authorization" || name == "proxy-authorization";
            }), inviteHeaders.end());
            call->inviteCseq = seq;
            call->inviteTransaction = tx;
            value->calls[call->callId] = call;
            return finish({"invite-offer", response(message, 100, "Trying", {}, "", peerIp, peerPort), "", call->callId, peerIp, std::to_string(peerPort), std::to_string(call->remoteRtpPort), std::to_string(call->payload)});
        }
        if (method == "ack") {
            auto found = value->calls.find(message.header("Call-ID"));
            if (found != value->calls.end()) {
                auto call = found->second;
                if (call->remoteIp == peerIp && call->remoteSipPort == peerPort &&
                    call->fromTag == headerTag(message.header("From")) &&
                    !call->toTag.empty() && call->toTag == headerTag(message.header("To")) &&
                    seq == call->inviteCseq) {
                    call->acked = true;
                    call->finalInviteResponse.clear();
                    return finish({"ack", "", "", call->callId});
                }
                return finish({"unmatched-ack", "", "", message.header("Call-ID")});
            }
            // Non-2xx ACK is transaction scoped, not a dialog-establishment ACK.
            std::get<4>(tx) = "invite";
            auto original = value->transactions.find(tx);
            if (original != value->transactions.end()) {
                auto reply = parseSip(original->second.reply);
                if (reply.status >= 300 && reply.header("Call-ID") == message.header("Call-ID") &&
                    reply.header("CSeq") == std::to_string(seq) + " INVITE" &&
                    headerTag(reply.header("To")) == headerTag(message.header("To")) &&
                    headerTag(reply.header("From")) == headerTag(message.header("From")))
                    return finish({"ack", "", "", message.header("Call-ID")});
            }
            return finish({"unmatched-ack", "", "", message.header("Call-ID")});
        }
        if (method == "bye") {
            auto callId = message.header("Call-ID");
            auto found = value->calls.find(callId);
            if (found == value->calls.end() || found->second->remoteIp != peerIp || found->second->remoteSipPort != peerPort ||
                found->second->fromTag != headerTag(message.header("From")) ||
                found->second->toTag.empty() || headerTag(message.header("To")) != found->second->toTag)
                return finish({"dialog-not-found", response(message, 481, "Call/Transaction Does Not Exist", {}, "", peerIp, peerPort), "", callId});
            if (seq <= found->second->inviteCseq)
                return finish({"dialog-cseq-rejected", response(message, 500, "Server Internal Error", {}, "", peerIp, peerPort), "", callId});
            auto reply = response(message, 200, "OK", {}, "", peerIp, peerPort);
            value->calls.erase(found);
            return finish({"bye", reply, "", callId});
        }
        if (method == "cancel") return finish({"cancel-not-found", response(message, 481, "Call/Transaction Does Not Exist", {}, "", peerIp, peerPort), "", message.header("Call-ID")});
        return finish({"method-not-allowed", response(message, 405, "Method Not Allowed", {{"Allow", "INVITE, ACK, BYE, CANCEL, OPTIONS, REGISTER"}}, "", peerIp, peerPort), "", message.method});
    } catch (const CryptoFailure &) {
        return event(context, {"crypto-unavailable", "", ""});
    } catch (const std::exception &error) {
        (void)error;
        return event(context, {"malformed", "", ""});
    }
}

RexxRoutine4(RexxObjectPtr, sip_engine_accept_invite, uint64_t, id, CSTRING, callId, int, localRtpPort, OPTIONAL_int, localSipPort) {
    try {
        CryptoScope crypto(context);
        auto value = server(id);
        auto found = value->calls.find(callId);
        if (found == value->calls.end()) throw std::runtime_error("SIP call offer not found");
        auto call = found->second;
        SipMessage message = call->inviteMessage;
        if (call->toTag.empty()) call->toTag = tag();
        for (auto &h : message.headers)
            if (lower(h.name) == "to") h.value += ";tag=" + call->toTag;
        auto body = sdp(value->ip, localRtpPort, call->payload);
        auto ok = response(message, 200, "OK", {{"Contact", "<sip:oorexx@" + value->ip + ":" + std::to_string(localSipPort > 0 ? localSipPort : 5060) + ">"}}, body, call->remoteIp, call->remoteSipPort);
        auto tx = value->transactions.find(call->inviteTransaction);
        if (tx == value->transactions.end()) throw std::runtime_error("SIP INVITE transaction missing");
        tx->second.reply = ok;
        const auto now = std::chrono::steady_clock::now();
        tx->second.expires = now + std::chrono::seconds(32);
        call->finalInviteResponse = ok;
        call->nextInviteRetry = now + std::chrono::milliseconds(500);
        call->inviteDeadline = now + std::chrono::seconds(32);
        return event(context, {"invite", ok, call->callId, call->remoteIp, std::to_string(call->remoteSipPort), std::to_string(call->remoteRtpPort), std::to_string(localRtpPort), std::to_string(call->payload)});
    } catch (const std::exception &error) {
        return fail(context, error);
    }
}

// UAS 2xx reliability is independent of UAC transaction retransmission.
RexxRoutine1(int, sip_engine_next_timer_ms, uint64_t, id) {
    (void)context;
    try {
        auto value = server(id);
        auto now = std::chrono::steady_clock::now();
        int delay = -1;
        for (const auto &entry : value->calls) {
            const auto &call = entry.second;
            if (call->acked || call->finalInviteResponse.empty()) continue;
            auto due = std::min(call->nextInviteRetry, call->inviteDeadline);
            auto ms = std::chrono::ceil<std::chrono::milliseconds>(due - now).count();
            int candidate = static_cast<int>(std::max<int64_t>(0, ms));
            if (delay < 0 || candidate < delay) delay = candidate;
        }
        return delay;
    } catch (...) { return -1; }
}

RexxRoutine1(RexxObjectPtr, sip_engine_due_invites, uint64_t, id) {
    try {
        auto value = server(id);
        auto now = std::chrono::steady_clock::now();
        std::vector<std::vector<std::string>> output;
        expireTransactions(*value);
        for (auto it = value->calls.begin(); it != value->calls.end();) {
            auto call = it->second;
            if (call->acked || call->finalInviteResponse.empty()) { ++it; continue; }
            if (now >= call->inviteDeadline) {
                output.push_back({"expired", "", call->remoteIp, std::to_string(call->remoteSipPort), call->callId});
                it = value->calls.erase(it);
                continue;
            }
            if (now >= call->nextInviteRetry) {
                output.push_back({"resend", call->finalInviteResponse, call->remoteIp, std::to_string(call->remoteSipPort), call->callId});
                call->inviteRetryMs = std::min(4000, call->inviteRetryMs * 2);
                call->nextInviteRetry = now + std::chrono::milliseconds(call->inviteRetryMs);
            }
            ++it;
        }
        auto result = context->NewArray(output.size());
        for (size_t i = 0; i < output.size(); ++i)
            context->ArrayPut(result, event(context, output[i]), i + 1);
        return result;
    } catch (const std::exception &error) { return fail(context, error); }
}

RexxRoutine1(int, sip_engine_close, uint64_t, id) {
    (void)context;
    std::lock_guard<std::mutex> guard(gmu);
    return servers.erase(id) ? 1 : 0;
}

RexxRoutine0(uint64_t, sip_epoch_seconds) {
    (void)context;
    return static_cast<uint64_t>(std::time(nullptr));
}

// Media deadlines must not follow wall-clock adjustments.
RexxRoutine0(uint64_t, sip_monotonic_millis) {
    (void)context;
    return static_cast<uint64_t>(std::chrono::duration_cast<std::chrono::milliseconds>(
        std::chrono::steady_clock::now().time_since_epoch()).count());
}

RexxRoutine0(uint64_t, sip_epoch_millis) {
    (void)context;
    return static_cast<uint64_t>(std::chrono::duration_cast<std::chrono::milliseconds>(std::chrono::system_clock::now().time_since_epoch()).count());
}

RexxRoutine0(CSTRING, sip_random_token) {
    (void)context;
    static thread_local std::string value;
    try { CryptoScope crypto(context); value = nonce(); return value.c_str(); }
    catch (const std::exception &error) { fail(context, error); return ""; }
}

RexxRoutine2(CSTRING, sip_message_header, CSTRING, raw, CSTRING, name) {
    (void)context;
    static thread_local std::string value;
    try { value = parseSip(raw).header(name); return value.c_str(); }
    catch (...) { value.clear(); return value.c_str(); }
}

RexxRoutine1(int, sip_message_status, CSTRING, raw) {
    (void)context;
    try { return parseSip(raw).status; }
    catch (...) { return 0; }
}

RexxRoutine1(RexxObjectPtr, sip_uri_target, CSTRING, uri) {
    try {
        std::string host;
        int port = 0;
        uriHostPort(uri, host, port);
        return event(context, {host, std::to_string(port)});
    } catch (const std::exception &error) {
        return fail(context, error);
    }
}

RexxRoutine5(CSTRING, sip_digest_authorization, CSTRING, challenge, CSTRING, user, CSTRING, password, CSTRING, method, CSTRING, uri) {
    (void)context;
    static thread_local std::string value;
    try {
        CryptoScope crypto(context);
        auto fields = digestFields(challenge);
        std::string algorithm = fields["algorithm"].empty() ? "MD5" : fields["algorithm"];
        std::string nonceCount = "00000001";
        std::string clientNonce = nonce().substr(0, 16);
        std::string qop = "auth";
        auto responseValue = digestResponse(algorithm, user, fields["realm"], password, method, uri, fields["nonce"], nonceCount, clientNonce, qop);
        std::ostringstream output;
        output << "Digest username=\"" << user << "\", realm=\"" << fields["realm"] << "\", nonce=\"" << fields["nonce"] << "\", uri=\"" << uri << "\", response=\"" << responseValue << "\", algorithm=" << algorithm << ", qop=" << qop << ", nc=" << nonceCount << ", cnonce=\"" << clientNonce << "\"";
        value = output.str();
        return value.c_str();
    } catch (...) {
        value.clear();
        return value.c_str();
    }
}

RexxRoutine2(RexxObjectPtr, sip_crypto_hash, CSTRING, algorithm, RexxStringObject, data) {
    try {
        CryptoScope crypto(context);
        const auto md = mdFor(algorithm);
        if (!md) throw CryptoFailure();
        auto value = hexDigest(md, std::string(context->StringData(data), context->StringLength(data)));
        return context->NewString(value.data(), value.size());
    } catch (const std::exception &error) { return fail(context,error); }
}
RexxRoutine2(int, sip_crypto_equal, RexxStringObject, a, RexxStringObject, b) {
    try {
        CryptoScope crypto(context);
        return equalDigest(std::string(context->StringData(a),context->StringLength(a)),
                           std::string(context->StringData(b),context->StringLength(b)));
    } catch (const std::exception &error) { fail(context,error); return 0; }
}

RexxRoutineEntry sip_routines[] = {
    REXX_TYPED_ROUTINE(sip_native_version, sip_native_version),
    REXX_TYPED_ROUTINE(sip_engine_open, sip_engine_open),
    REXX_TYPED_ROUTINE(sip_engine_process, sip_engine_process),
    REXX_TYPED_ROUTINE(sip_engine_transaction_fresh, sip_engine_transaction_fresh),
    REXX_TYPED_ROUTINE(sip_engine_accept_invite, sip_engine_accept_invite),
    REXX_TYPED_ROUTINE(sip_server_set_credential, sip_server_set_credential),
    REXX_TYPED_ROUTINE(sip_server_remove_credential, sip_server_remove_credential),
    REXX_TYPED_ROUTINE(sip_message_auth_user, sip_message_auth_user),
    REXX_TYPED_ROUTINE(sip_server_set_auth_algorithm, sip_server_set_auth_algorithm),
    REXX_TYPED_ROUTINE(sip_engine_close, sip_engine_close),
    REXX_TYPED_ROUTINE(sip_engine_next_timer_ms, sip_engine_next_timer_ms),
    REXX_TYPED_ROUTINE(sip_engine_due_invites, sip_engine_due_invites),
    REXX_TYPED_ROUTINE(sip_epoch_seconds, sip_epoch_seconds),
    REXX_TYPED_ROUTINE(sip_epoch_millis, sip_epoch_millis),
    REXX_TYPED_ROUTINE(sip_monotonic_millis, sip_monotonic_millis),
    REXX_TYPED_ROUTINE(sip_random_token, sip_random_token),
    REXX_TYPED_ROUTINE(sip_crypto_hash, sip_crypto_hash),
    REXX_TYPED_ROUTINE(sip_crypto_equal, sip_crypto_equal),
    REXX_TYPED_ROUTINE(sip_message_header, sip_message_header),
    REXX_TYPED_ROUTINE(sip_message_status, sip_message_status),
    REXX_TYPED_ROUTINE(sip_uri_target, sip_uri_target),
    REXX_TYPED_ROUTINE(sip_digest_authorization, sip_digest_authorization),
    REXX_LAST_ROUTINE()
};

RexxPackageEntry oorexx_sip_package_entry = {
    STANDARD_PACKAGE_HEADER REXX_INTERPRETER_5_0_0,
    "oorexx_sip",
    "0.1-dev22",
    NULL,
    NULL,
    sip_routines,
    NULL
};
OOREXX_GET_PACKAGE(oorexx_sip);