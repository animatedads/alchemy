from pathlib import Path
import tempfile

class StreamingProvider:
    def __init__(self):
        self.sessions = {}
        self.next_id = 0
        self.recognition = {}
        self.next_rid = 0

    def synthesize_to_file(self, text, voice='', language='', profile=''):
        fd, path = tempfile.mkstemp(prefix='speech-macro-batch-', suffix='.wav')
        Path(path).write_bytes(b'RIFFfake')
        return path

    def begin_synthesis(self, text, voice='', language='', profile=''):
        self.next_id += 1
        sid = f's{self.next_id}'
        self.sessions[sid] = {'seq': 0, 'text': text, 'cancelled': False, 'profile': profile}
        return sid

    def next_synthesis_chunk(self, sid, timeout_ms=1000):
        state = self.sessions[sid]
        if state['cancelled']:
            del self.sessions[sid]
            return f"END|{state['seq']}|0|"
        if state['seq'] >= 2:
            del self.sessions[sid]
            return f"END|{state['seq']}|0|"
        state['seq'] += 1
        payload = f"pcm-{state['text']}-{state['seq']}".encode()
        fd, path = tempfile.mkstemp(prefix='speech-macro-stream-', suffix='.pcm')
        Path(path).write_bytes(payload)
        return f"DATA|{state['seq']}|{len(payload)}|{path}"

    def cancel_synthesis(self, sid):
        if sid not in self.sessions:
            return False
        self.sessions[sid]['cancelled'] = True
        return True

    def release_synthesis_chunk(self, ref):
        p = Path(ref)
        try:
            p.unlink()
            return True
        except FileNotFoundError:
            return False

    def transcribe_file(self, path, language=''):
        return 'batch transcript'

    def begin_recognition(self, language='', sample_rate=16000, bits_per_sample=16, channels=1):
        self.next_rid += 1
        sid = f'r{self.next_rid}'
        self.recognition[sid] = {'seq': 0, 'chunks': 0, 'ended': False, 'cancelled': False}
        return sid

    def push_recognition_chunk(self, sid, chunk_ref):
        if sid not in self.recognition:
            return False
        self.recognition[sid]['chunks'] += 1
        return True

    def end_recognition_input(self, sid):
        if sid not in self.recognition:
            return False
        self.recognition[sid]['ended'] = True
        return True

    def next_recognition_event(self, sid, timeout_ms=1000):
        state = self.recognition[sid]
        state['seq'] += 1
        seq = state['seq']
        if state['cancelled']:
            del self.recognition[sid]
            return f'END|{seq}|'
        if seq == 1:
            return f"PARTIAL|{seq}|{'hello'.encode().hex()}"
        if seq == 2:
            return f"FINAL|{seq}|{'hello macrospace'.encode().hex()}"
        if state['ended']:
            del self.recognition[sid]
            return f'END|{seq}|'
        return 'WAIT|0|'

    def cancel_recognition(self, sid):
        if sid not in self.recognition:
            return False
        self.recognition[sid]['cancelled'] = True
        return True
