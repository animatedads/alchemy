// Qualification signer ONLY: ephemeral single-key process, separate from serving module.
#include <oorexxapi.h>
#include <openssl/evp.h>
#include <openssl/ec.h>
#include <openssl/core_names.h>
#include <openssl/params.h>
#include <cstring>
static EVP_PKEY* key=nullptr;
RexxRoutine0(RexxObjectPtr,DnsLabSignerNew) {
    EVP_PKEY_free(key);key=nullptr;
    EVP_PKEY_CTX* ctx=EVP_PKEY_CTX_new_from_name(nullptr,"EC",nullptr);
    if (!ctx) return context->Nil();
    char group[]="prime256v1";
    OSSL_PARAM p[]={OSSL_PARAM_construct_utf8_string(OSSL_PKEY_PARAM_GROUP_NAME,group,0),OSSL_PARAM_construct_end()};
    bool ok=EVP_PKEY_keygen_init(ctx)==1 && EVP_PKEY_CTX_set_params(ctx,p)==1 && EVP_PKEY_generate(ctx,&key)==1;
    EVP_PKEY_CTX_free(ctx);
    if (!ok) {EVP_PKEY_free(key);key=nullptr;return context->Nil();}
    unsigned char pub[65];size_t n=0;
    if (EVP_PKEY_get_octet_string_param(key,OSSL_PKEY_PARAM_PUB_KEY,pub,sizeof(pub),&n)!=1 || n!=65 || pub[0]!=4) return context->Nil();
    unsigned char dnskey[68]={1,1,3,13};std::memcpy(dnskey+4,pub+1,64);
    return context->String(reinterpret_cast<char*>(dnskey),68);
}
RexxRoutine1(RexxObjectPtr,DnsLabSignerSign,RexxStringObject,material) {
    if (!key) return context->Nil();
    EVP_MD_CTX* ctx=EVP_MD_CTX_new();
    if (!ctx) return context->Nil();
    unsigned char der[80];size_t n=sizeof(der);
    bool ok=EVP_DigestSignInit(ctx,nullptr,EVP_sha256(),nullptr,key)==1 &&
        EVP_DigestSign(ctx,der,&n,reinterpret_cast<const unsigned char*>(context->StringData(material)),context->StringLength(material))==1;
    EVP_MD_CTX_free(ctx);
    if (!ok) return context->Nil();
    const unsigned char* p=der;ECDSA_SIG* s=d2i_ECDSA_SIG(nullptr,&p,n);
    if (!s) return context->Nil();
    const BIGNUM *r,*v;ECDSA_SIG_get0(s,&r,&v);
    unsigned char sig[64];
    ok=BN_bn2binpad(r,sig,32)==32 && BN_bn2binpad(v,sig+32,32)==32;
    ECDSA_SIG_free(s);
    if (!ok) return context->Nil();
    return context->String(reinterpret_cast<char*>(sig),64);
}
RexxRoutine0(logical_t,DnsLabSignerClose) {
    (void)context;EVP_PKEY_free(key);key=nullptr;return true;
}
RexxRoutineEntry routines[]={REXX_TYPED_ROUTINE(DnsLabSignerNew,DnsLabSignerNew),
    REXX_TYPED_ROUTINE(DnsLabSignerSign,DnsLabSignerSign),
    REXX_TYPED_ROUTINE(DnsLabSignerClose,DnsLabSignerClose),REXX_LAST_ROUTINE()};
RexxPackageEntry dns_lab_signer_package_entry={
    STANDARD_PACKAGE_HEADER REXX_INTERPRETER_5_0_0,
    "dns_lab_signer","0.1",nullptr,nullptr,routines,nullptr
};
OOREXX_GET_PACKAGE(dns_lab_signer);
