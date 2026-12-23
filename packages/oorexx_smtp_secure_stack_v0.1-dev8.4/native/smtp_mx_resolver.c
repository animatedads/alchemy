/* Compatibility provider for Linux ooRexx runtimes predating Network~lookup.
 * libc performs resolution and packet parsing in-process.  No DNS subprocess.
 * Return 0: validated answers/NODATA, 1: NXDOMAIN, 2: temporary/invalid.
 * A nonzero fixture_port is reserved to the isolated qualification harness. */
#include <arpa/inet.h>
#include <arpa/nameser.h>
#include <netdb.h>
#include <resolv.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include <strings.h>

int smtp_mx_lookup(const char *domain, unsigned fixture_port, char *out, unsigned capacity)
{
    struct __res_state resolver = {0};
    unsigned char wire[65536], request[1024];
    char query[256], exchange[NS_MAXDNAME], owner[NS_MAXDNAME];
    ns_msg message;
    ns_rr rr;
    int length, request_len, result = 2, count, matches = 0;
    size_t used = 0, domain_len;
    if (!domain || !out || capacity < 1 || fixture_port > 65535) return 2;
    out[0] = 0;
    domain_len = strlen(domain);
    if (!domain_len || domain_len > 253) return 2;
    /* Do not allow the resolver's search suffix to change the recipient. */
    if (snprintf(query, sizeof(query), "%s.", domain) >= (int)sizeof(query)) return 2;
    if (res_ninit(&resolver) != 0) return 2;
    resolver.retrans = 3;
    resolver.retry = 2;
    if (fixture_port) {
        resolver.nscount = 1;
        memset(&resolver.nsaddr_list[0], 0, sizeof(resolver.nsaddr_list[0]));
        resolver.nsaddr_list[0].sin_family = AF_INET;
        resolver.nsaddr_list[0].sin_addr.s_addr = htonl(INADDR_LOOPBACK);
        resolver.nsaddr_list[0].sin_port = htons((uint16_t)fixture_port);
    }
    request_len = res_nmkquery(&resolver, ns_o_query, query, ns_c_in, ns_t_mx,
                              NULL, 0, NULL, request, sizeof(request));
    if (request_len < 0) goto done;
    length = res_nsend(&resolver, request, request_len, wire, sizeof(wire));
    if (length < 0 || length > (int)sizeof(wire) || ns_initparse(wire,length,&message) < 0 ||
        !ns_msg_getflag(message,ns_f_qr) || ns_msg_getflag(message,ns_f_tc) ||
        ns_msg_getflag(message,ns_f_opcode) != ns_o_query ||
        ns_msg_count(message,ns_s_qd) != 1 ||
        ns_parserr(&message,ns_s_qd,0,&rr) < 0 ||
        ns_rr_type(rr) != ns_t_mx || ns_rr_class(rr) != ns_c_in ||
        strcasecmp(ns_rr_name(rr),domain) != 0) goto done;
    if (ns_msg_getflag(message,ns_f_rcode) == ns_r_nxdomain) { result = 1; goto done; }
    if (ns_msg_getflag(message,ns_f_rcode) != ns_r_noerror) goto done;
    count = ns_msg_count(message,ns_s_an);
    if (count == 0) { result = 0; goto done; }
    strcpy(owner,domain);
    /* Follow only a finite, unambiguous CNAME chain from the question.
       MX records for unrelated owners must never become delivery targets. */
    for (int depth = 0; depth <= 16; ++depth) {
        int aliases = 0;
        for (int i = 0; i < count; ++i) {
            if (ns_parserr(&message,ns_s_an,i,&rr) < 0) goto done;
            if (ns_rr_class(rr) != ns_c_in || strcasecmp(ns_rr_name(rr),owner) != 0 ||
                ns_rr_type(rr) != ns_t_cname) continue;
            if (++aliases > 1) goto done;
            int n = dn_expand(wire,wire+length,ns_rr_rdata(rr),exchange,sizeof(exchange));
            if (n < 0 || n != ns_rr_rdlen(rr) || !exchange[0]) goto done;
        }
        if (!aliases) break;
        if (depth == 16 || strcasecmp(owner,exchange)==0) goto done;
        strcpy(owner,exchange);
    }
    for (int i = 0; i < count; ++i) {
        if (ns_parserr(&message,ns_s_an,i,&rr) < 0) goto done;
        if (ns_rr_class(rr) != ns_c_in) continue;
        if (ns_rr_type(rr) != ns_t_mx || strcasecmp(ns_rr_name(rr),owner) != 0) continue;
        if (ns_rr_rdlen(rr) < 3) goto done;
        const unsigned char *rd = ns_rr_rdata(rr);
        int decoded = dn_expand(wire,wire+length,rd+2,exchange,sizeof(exchange));
        if (decoded < 0 || decoded != ns_rr_rdlen(rr)-2) goto done;
        if (!exchange[0]) strcpy(exchange,".");
        /* mx names may only contain printable LDH labels; prohibit injection
           into the simple newline-delimited Foreign Runtime ABI. */
        for (const char *p = exchange; *p; p++)
            if (!((*p >= 'A' && *p <= 'Z') || (*p >= 'a' && *p <= 'z') ||
                  (*p >= '0' && *p <= '9') || *p == '-' || *p == '.')) goto done;
        int wrote = snprintf(out+used,capacity-used,"%u %s\n",ns_get16(rd),exchange);
        if (wrote < 0 || (size_t)wrote >= capacity-used) goto done;
        used += (size_t)wrote;
        matches++;
    }
    /* An unrelated or CNAME-only answer is not proof of MX NODATA. */
    if (!matches) goto done;
    result = 0;
done:
    res_nclose(&resolver);
    if (result) out[0] = 0;
    return result;
}
