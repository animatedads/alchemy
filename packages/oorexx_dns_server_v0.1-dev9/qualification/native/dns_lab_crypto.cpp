// Qualification-only OpenSSL provider. No private keys, no key generation,
// no shell process. Production requires accepted estate Crypto/ForeignRuntime.
#include <oorexxapi.h>
#include <openssl/evp.h>
#include <openssl/ec.h>
#include <openssl/core_names.h>
#include <openssl/params.h>
#include <cstring>
RexxRoutine1(RexxObjectPtr,DnsLabSha1,RexxStringObject,bytes) {
    unsigned char digest[EVP_MAX_MD_SIZE]; unsigned int n=0;
    if (EVP_Digest(context->StringData(bytes),context->StringLength(bytes),
          digest,&n,EVP_sha1(),nullptr)!=1 || n!=20) return context->Nil();
    return context->String(reinterpret_cast<char*>(digest),n);
}
RexxRoutine1(RexxObjectPtr,DnsLabSha256,RexxStringObject,bytes) {
    unsigned char digest[EVP_MAX_MD_SIZE]; unsigned int n=0;
    if (EVP_Digest(context->StringData(bytes),context->StringLength(bytes),
          digest,&n,EVP_sha256(),nullptr)!=1 || n!=32) return context->Nil();
    return context->String(reinterpret_cast<char*>(digest),n);
}
RexxRoutine3(logical_t,DnsLabVerifyP256,RexxStringObject,key,RexxStringObject,material,RexxStringObject,signature) {
    if (context->StringLength(key)!=64 || context->StringLength(signature)!=64) return false;
    unsigned char pub[65]={4};
    std::memcpy(pub+1,context->StringData(key),64);
    char group[]="prime256v1";
    OSSL_PARAM params[]={OSSL_PARAM_construct_utf8_string(OSSL_PKEY_PARAM_GROUP_NAME,group,0),
         OSSL_PARAM_construct_octet_string(OSSL_PKEY_PARAM_PUB_KEY,pub,sizeof(pub)),OSSL_PARAM_construct_end()};
    EVP_PKEY_CTX* pctx=EVP_PKEY_CTX_new_from_name(nullptr,"EC",nullptr);
    EVP_PKEY* pkey=nullptr;
    if (!pctx) return false;
    bool ok=EVP_PKEY_fromdata_init(pctx)==1 &&
            EVP_PKEY_fromdata(pctx,&pkey,EVP_PKEY_PUBLIC_KEY,params)==1;
    EVP_PKEY_CTX_free(pctx);
    if (!ok) { EVP_PKEY_free(pkey); return false; }
    const unsigned char* sig=reinterpret_cast<const unsigned char*>(context->StringData(signature));
    BIGNUM* r=BN_bin2bn(sig,32,nullptr);
    BIGNUM* s=BN_bin2bn(sig+32,32,nullptr);
    ECDSA_SIG* es=ECDSA_SIG_new();
    if (!r || !s || !es || ECDSA_SIG_set0(es,r,s)!=1) {
        BN_free(r);BN_free(s);ECDSA_SIG_free(es);EVP_PKEY_free(pkey);return false;
    }
    unsigned char* der=nullptr;
    int derlen=i2d_ECDSA_SIG(es,&der);
    EVP_MD_CTX* ctx=EVP_MD_CTX_new();
    ok=derlen>0 && ctx && EVP_DigestVerifyInit(ctx,nullptr,EVP_sha256(),nullptr,pkey)==1 &&
        EVP_DigestVerify(ctx,der,derlen,reinterpret_cast<const unsigned char*>(context->StringData(material)),
                         context->StringLength(material))==1;
    EVP_MD_CTX_free(ctx);OPENSSL_free(der);ECDSA_SIG_free(es);EVP_PKEY_free(pkey);
    return ok;
}
RexxRoutineEntry routines[]={
    REXX_TYPED_ROUTINE(DnsLabSha1,DnsLabSha1),
    REXX_TYPED_ROUTINE(DnsLabSha256,DnsLabSha256),
    REXX_TYPED_ROUTINE(DnsLabVerifyP256,DnsLabVerifyP256),
    REXX_LAST_ROUTINE()
};
RexxPackageEntry dns_lab_crypto_package_entry={
    STANDARD_PACKAGE_HEADER REXX_INTERPRETER_5_0_0,
    "dns_lab_crypto","0.1",nullptr,nullptr,routines,nullptr
};
OOREXX_GET_PACKAGE(dns_lab_crypto);
