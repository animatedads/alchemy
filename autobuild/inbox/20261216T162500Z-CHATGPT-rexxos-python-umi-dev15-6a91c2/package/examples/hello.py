# Provision input/data (kind 1), work (kind 2), output/report (kind 3).
import json

def main(arg, slots):
    data = slots.read('input/data')
    slots.write('work', data + arg)
    report = json.dumps({'length': len(slots.read('work')),
                         'generation': slots.generation,
                         'invocation': slots.invocation})
    slots.write('output/report', report.encode('utf-8'))
    print('Python job completed')
    return '42'
