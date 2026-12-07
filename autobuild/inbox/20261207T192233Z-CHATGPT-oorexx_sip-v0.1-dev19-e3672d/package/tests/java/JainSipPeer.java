package alchemy.sip.test;

import java.util.*;
import java.util.concurrent.*;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import javax.sip.*;
import javax.sip.address.*;
import javax.sip.header.*;
import javax.sip.message.*;

/** Independent NIST JAIN-SIP UAC. BSF calls runSuite; main is a diagnostic only. */
public final class JainSipPeer implements SipListener {
    private SipStack stack;
    private SipProvider provider;
    private AddressFactory addresses;
    private HeaderFactory headers;
    private MessageFactory messages;
    private ListeningPoint point;
    private int serverPort;
    private final BlockingQueue<ResponseEvent> responses = new LinkedBlockingQueue<>();
    private final BlockingQueue<String> failures = new LinkedBlockingQueue<>();
    private final String tag = UUID.randomUUID().toString().replace("-", "");
    private String user = "1001";
    private static final String PASSWORD = "fixture-only";
    private static final String HOST = "127.0.0.1";

    public String runSuite(String server, String local) throws Exception {
        serverPort = Integer.parseInt(server);
        int localPort = Integer.parseInt(local);
        if (serverPort < 1 || localPort < 1) throw new IllegalArgumentException("ports");
        SipFactory factory = SipFactory.getInstance();
        factory.setPathName("gov.nist");
        Properties p = new Properties();
        p.setProperty("javax.sip.STACK_NAME", "alchemy-test-" + UUID.randomUUID());
        p.setProperty("javax.sip.IP_ADDRESS", HOST);
        p.setProperty("gov.nist.javax.sip.TRACE_LEVEL", "0");
        p.setProperty("javax.sip.AUTOMATIC_DIALOG_SUPPORT", "on");
        try {
            stack = factory.createSipStack(p);
            addresses = factory.createAddressFactory();
            headers = factory.createHeaderFactory();
            messages = factory.createMessageFactory();
            point = stack.createListeningPoint(HOST, localPort, ListeningPoint.UDP);
            provider = stack.createSipProvider(point);
            provider.addSipListener(this);
            stack.start();
            CallIdHeader reg = provider.getNewCallId();
            Request opt = request(Request.OPTIONS, provider.getNewCallId(), 1, null, false, 3600);
            send(opt, 200, "OPTIONS");
            Request initial = request(Request.REGISTER, reg, 1, null, false, 3600);
            ResponseEvent c = send(initial, 401, "REGISTER challenge");
            Request wrong = request(Request.REGISTER, reg, 2, c.getResponse(), false, 3600);
            authorize(wrong,c.getResponse(),"wrong-password");
            c = send(wrong,401,"wrong password denied");
            Request valid = request(Request.REGISTER, reg, 3, c.getResponse(), false, 3600);
            send(valid,200,"REGISTER SHA-256");
            CallIdHeader dialogId = provider.getNewCallId();
            c = send(request(Request.INVITE,dialogId,1,null,true,3600),401,"INVITE challenge");
            ResponseEvent accepted = send(request(Request.INVITE,dialogId,2,c.getResponse(),true,3600),200,"INVITE SHA-256");
            Response resp = accepted.getResponse();
            check(resp.getRawContent() != null && new String(resp.getRawContent(),StandardCharsets.US_ASCII).contains("m=audio "), "SDP answer");
            Dialog dialog = accepted.getDialog();
            if (dialog == null && accepted.getClientTransaction() != null) dialog = accepted.getClientTransaction().getDialog();
            check(dialog != null,"JAIN dialog created");
            Request ack = dialog.createAck(2);
            dialog.sendAck(ack);
            System.out.println("PASS dialog ACK");
            Request bye = dialog.createRequest(Request.BYE);
            ClientTransaction ct = provider.getNewClientTransaction(bye);
            dialog.sendRequest(ct);
            await(bye,200,"dialog BYE");
            c = send(request(Request.REGISTER,reg,4,null,false,0),401,"unregister challenge");
            send(request(Request.REGISTER,reg,5,c.getResponse(),false,0),200,"unregister");
            if (!failures.isEmpty()) throw new IllegalStateException(failures.peek());
            return "PASS JAIN-SIP UAC wire suite";
        } finally {
            if (provider != null) provider.removeSipListener(this);
            if (stack != null) stack.stop();
        }
    }

    private Request request(String method, CallIdHeader id, long seq, Response challenge, boolean sdp, int expires) throws Exception {
        SipURI target = addresses.createSipURI(method.equals(Request.REGISTER) ? null : "oorexx", HOST);
        target.setPort(serverPort);
        SipURI aor = addresses.createSipURI(user, HOST);
        SipURI remote = addresses.createSipURI(method.equals(Request.REGISTER) ? user : "oorexx", HOST);
        Address from = addresses.createAddress(aor);
        Address to = addresses.createAddress(remote);
        ViaHeader via = headers.createViaHeader(HOST, point.getPort(), ListeningPoint.UDP, null);
        via.setRPort();
        Request r = messages.createRequest(target,method,(CallIdHeader)id.clone(),
            headers.createCSeqHeader(seq, method), headers.createFromHeader(from,tag),
            headers.createToHeader(to,null), Collections.singletonList(via),headers.createMaxForwardsHeader(70));
        SipURI contact = addresses.createSipURI(user, HOST);
        contact.setPort(point.getPort());
        r.addHeader(headers.createContactHeader(addresses.createAddress(contact)));
        if (method.equals(Request.REGISTER)) r.addHeader(headers.createExpiresHeader(expires));
        if (sdp) {
            String body = "v=0\r\no=jain 1 1 IN IP4 127.0.0.1\r\ns=jain\r\nc=IN IP4 127.0.0.1\r\nt=0 0\r\nm=audio 40000 RTP/AVP 0\r\na=rtpmap:0 PCMU/8000\r\n";
            r.setContent(body,headers.createContentTypeHeader("application","sdp"));
        }
        if (challenge != null) authorize(r,challenge,PASSWORD);
        return r;
    }

    private void authorize(Request r, Response challenge, String password) throws Exception {
        WWWAuthenticateHeader w = (WWWAuthenticateHeader)challenge.getHeader(WWWAuthenticateHeader.NAME);
        check(w != null && "SHA-256".equalsIgnoreCase(w.getAlgorithm()) && "auth".equals(w.getQop()),"SHA-256 qop challenge");
        String uri = r.getRequestURI().toString(), cn = UUID.randomUUID().toString().replace("-","");
        String ha1 = hash(user+":"+w.getRealm()+":"+password), ha2 = hash(r.getMethod()+":"+uri);
        String digest=hash(ha1+":"+w.getNonce()+":00000001:"+cn+":auth:"+ha2);
        AuthorizationHeader a=headers.createAuthorizationHeader("Digest");
        a.setUsername(user); a.setRealm(w.getRealm()); a.setNonce(w.getNonce());
        a.setURI(r.getRequestURI()); a.setAlgorithm("SHA-256"); a.setQop("auth");
        a.setNonceCount(1); a.setCNonce(cn); a.setResponse(digest);
        r.setHeader(a);
    }
    private static String hash(String s) throws Exception {
        byte[] digest=MessageDigest.getInstance("SHA-256").digest(s.getBytes(StandardCharsets.UTF_8));
        StringBuilder b=new StringBuilder(); for (byte x:digest) b.append(String.format("%02x",x&255)); return b.toString();
    }
    private ResponseEvent send(Request r,int status,String label) throws Exception {
        ClientTransaction ct=provider.getNewClientTransaction(r);
        ct.sendRequest();
        return await(r,status,label);
    }
    private ResponseEvent await(Request r,int status,String label) throws Exception {
        CSeqHeader wanted=(CSeqHeader)r.getHeader(CSeqHeader.NAME);
        CallIdHeader id=(CallIdHeader)r.getHeader(CallIdHeader.NAME);
        long until=System.nanoTime()+TimeUnit.SECONDS.toNanos(8);
        while (System.nanoTime()<until) {
            if (!failures.isEmpty()) throw new IllegalStateException(failures.peek());
            ResponseEvent e=responses.poll(100,TimeUnit.MILLISECONDS);
            if(e==null) continue;
            Response response=e.getResponse();
            CSeqHeader actual=(CSeqHeader)response.getHeader(CSeqHeader.NAME);
            CallIdHeader rid=(CallIdHeader)response.getHeader(CallIdHeader.NAME);
            if (actual.getSeqNumber()!=wanted.getSeqNumber() || !actual.getMethod().equals(wanted.getMethod()) || !rid.getCallId().equals(id.getCallId())) continue;
            if (response.getStatusCode()<200) continue;
            check(response.getStatusCode()==status,label+" expected "+status+" got "+response.getStatusCode());
            return e;
        }
        throw new IllegalStateException(label+" timed out; no matching final response");
    }
    private static void check(boolean ok,String label) { if(!ok) throw new IllegalStateException("FAIL "+label); System.out.println("PASS "+label); }
    @Override public void processResponse(ResponseEvent e) { responses.add(e); }
    @Override public void processRequest(RequestEvent e) { failures.add("unexpected inbound request"); }
    @Override public void processTimeout(TimeoutEvent e) { failures.add("JAIN timeout"); }
    @Override public void processIOException(IOExceptionEvent e) { failures.add("JAIN IO exception"); }
    @Override public void processTransactionTerminated(TransactionTerminatedEvent e) { }
    @Override public void processDialogTerminated(DialogTerminatedEvent e) { }
    public static void main(String[] args) {
        try { System.out.println(new JainSipPeer().runSuite(args[0],args[1])); System.exit(0); }
        catch (Exception e) { e.printStackTrace(); System.exit(1); }
    }
}
