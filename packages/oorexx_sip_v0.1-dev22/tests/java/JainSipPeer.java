package alchemy.sip.test;

import java.util.*;
import java.util.concurrent.*;
import java.nio.charset.StandardCharsets;
import java.nio.ByteBuffer;
import java.net.DatagramPacket;
import java.net.DatagramSocket;
import java.net.InetAddress;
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
    private DatagramSocket media;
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
            media = new DatagramSocket(0, InetAddress.getByName(HOST));
            media.setSoTimeout(3000);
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
            qualifyMedia(resp);
            Request bye = dialog.createRequest(Request.BYE);
            ClientTransaction ct = provider.getNewClientTransaction(bye);
            dialog.sendRequest(ct);
            await(bye,200,"dialog BYE");
            c = send(request(Request.REGISTER,reg,4,null,false,0),401,"unregister challenge");
            send(request(Request.REGISTER,reg,5,c.getResponse(),false,0),200,"unregister");
            if (!failures.isEmpty()) throw new IllegalStateException(failures.peek());
            return "PASS JAIN-SIP UAC wire suite";
        } finally {
            if (media != null) media.close();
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
            String body = "v=0\r\no=jain 1 1 IN IP4 127.0.0.1\r\ns=jain\r\nc=IN IP4 127.0.0.1\r\nt=0 0\r\nm=audio "+media.getLocalPort()+" RTP/AVP 0\r\na=rtpmap:0 PCMU/8000\r\n";
            r.setContent(body,headers.createContentTypeHeader("application","sdp"));
        }
        if (challenge != null) authorize(r,challenge,PASSWORD);
        return r;
    }


    // Actual UDP media, not merely an SDP declaration. RTP remains independent
    // of the JAIN signalling stack; known nonzero mu-law values round-trip.
    private void qualifyMedia(Response response) throws Exception {
        String sdp = new String(response.getRawContent(),StandardCharsets.US_ASCII);
        int port = -1;
        for (String line : sdp.split("\\r?\\n")) {
            if (line.startsWith("m=audio ")) {
                String[] parts=line.split(" ");
                if (parts.length >= 4 && parts[2].equals("RTP/AVP") && parts[3].equals("0"))
                    port=Integer.parseInt(parts[1]);
            }
        }
        check(port>0 && port<=65535,"negotiated RTP port");
        int[] codes={0xbf,0xaf,0x9f};
        InetAddress address=InetAddress.getByName(HOST);
        for (int i=0;i<codes.length;i++) {
            byte[] packet=new byte[172];
            ByteBuffer.wrap(packet).put((byte)0x80).put((byte)0).putShort((short)(i+1))
                .putInt(160*i).putInt(0x12345678);
            Arrays.fill(packet,12,packet.length,(byte)codes[i]);
            media.send(new DatagramPacket(packet,packet.length,address,port));
            Thread.sleep(20);
        }
        int prevSeq=-1; long prevTs=-1; int ssrc=0;
        for (int i=0;i<codes.length;i++) {
            DatagramPacket packet=new DatagramPacket(new byte[2048],2048);
            media.receive(packet);
            check(packet.getAddress().equals(address) && packet.getPort()==port && packet.getLength()==172,"RTP echo source and frame size");
            ByteBuffer bytes=ByteBuffer.wrap(packet.getData(),0,packet.getLength());
            check((bytes.get()&255)==0x80 && (bytes.get()&255)==0,"RTP version and payload");
            int seq=bytes.getShort()&65535; long ts=bytes.getInt()&0xffffffffL; int currentSsrc=bytes.getInt();
            if (i>0) check(((seq-prevSeq)&65535)==1 && ((ts-prevTs)&0xffffffffL)==160 && currentSsrc==ssrc,"RTP sample clock and sequence");
            while (bytes.hasRemaining()) if ((bytes.get()&255)!=codes[i]) throw new IllegalStateException("nonzero PCM echo mismatch");
            prevSeq=seq; prevTs=ts; ssrc=currentSsrc;
        }
        System.out.println("PASS JAIN-SIP actual three-frame RTP audio echo");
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
