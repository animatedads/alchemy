"""Journalled multi-step job plans for Computer (dev11; dev12 adds the preauthorised plan policy).

dev12 (REQ-00012119): `job plan policy NAME preauthorised` -- one operator grant, valid only while the plan's
hash is unchanged and every step job and undo job holds a valid preauthorised grant; then `job plan run NAME`
runs with no per-run token.  Resume and rollback keep their previews and confirmations.

A plan is an immutable ordered list of steps.  Each step names an already
registered job and either an already registered undo job or `noundo`.  A plan
confers no new authority: every command it can run was attested when its job
was registered, and every plan run, resume and rollback is previewed (each
step's exact command shown) and needs its own one-use confirmation.

Each plan run keeps a write-ahead journal.  A step is marked RUNNING, with its
run id, before it starts, and DONE/FAILED/... after.  The controller holds a
lock for as long as it drives the plan, so a killed controller is detectable
(lock released) and its last step can be reconciled with the job layer's
in-flight and final records.  After any interruption the operator chooses:
`job plan resume` (re-run from the first unfinished step) or
`job plan rollback` (run the undo jobs of attempted steps, newest first).
"""
import datetime as dt
import json
import os
from pathlib import Path
import re
import secrets
import time

import ComputerJobs as jobs

PLAN_RUN_SCHEMA = 'scotty.computer.plan-run/1'
PLAN_RUN_ID = re.compile(r'computer-plan-([a-z][a-z0-9_-]{0,39})-[a-f0-9]{16}\Z')
MAX_STEPS = 16
MAX_EVENTS = 200
# States a step can be left in.  Only DONE counts as finished work.
ATTEMPTED = {'DONE', 'FAILED', 'EXCEPTION', 'INTERRUPTED', 'ABANDONED', 'RUNNING'}
OPEN_PLAN = {'RUNNING', 'ROLLING_BACK'}


# ---------------------------------------------------------------- definition

def _parse_draft(text, error):
    words = text.split()
    if len(words) < 6 or [w.casefold() for w in words[:3]] != ['job', 'plan', 'draft']:
        raise error('Use: job plan draft NAME step JOB undo UNDO_JOB|noundo [step JOB undo UNDO_JOB|noundo ...]', 2)
    name = words[3].casefold()
    if not jobs.NAME.fullmatch(name):
        raise error('Plan name must be 1..40 lower-case letters, digits, _ or -', 2)
    steps, ix = [], 4
    while ix < len(words):
        if words[ix].casefold() != 'step' or ix + 2 >= len(words):
            raise error('Each step is: step JOB undo UNDO_JOB  or  step JOB noundo', 2)
        job = words[ix + 1].casefold()
        if words[ix + 2].casefold() == 'noundo':
            undo, ix = None, ix + 3
        elif words[ix + 2].casefold() == 'undo' and ix + 3 < len(words):
            undo, ix = words[ix + 3].casefold(), ix + 4
        else:
            raise error('Every step must say undo UNDO_JOB or noundo; nothing is left implicit', 2)
        for value in (job, undo):
            if value is not None and not jobs.NAME.fullmatch(value):
                raise error('Invalid job name in plan: ' + value, 2)
        if undo == job:
            raise error('A step cannot be its own undo job: ' + job, 2)
        steps.append({'job': job, 'undo': undo})
    if not 1 <= len(steps) <= MAX_STEPS:
        raise error('A plan has 1..16 steps', 2)
    return name, steps


def _bind_steps(steps, load, error):
    """Attach each job's registered definition hash (refuses unknown jobs)."""
    registry = load().get('jobs', {})
    bound = []
    for step in steps:
        item = {'job': step['job'], 'job_sha256': None, 'undo': step['undo'], 'undo_sha256': None}
        for key in ('job', 'undo'):
            name = step[key]
            if name is None:
                continue
            if name not in registry:
                raise error('Plan names a job that is not registered: ' + name, 4)
            jobs._validate_registered_job(name, load, error)
            item[key + '_sha256'] = registry[name]['definition_sha256']
        bound.append(item)
    return bound


def _registered_plan(name, load, error):
    plan = load().get('job_plans', {}).get(name)
    if not plan:
        raise error('Unknown registered plan: ' + name, 1)
    body = {'name': plan.get('name'), 'steps': plan.get('steps')}
    if body['name'] != name or not isinstance(body['steps'], list) or jobs._fingerprint(body) != plan.get('plan_sha256'):
        raise error('Registered plan hash mismatch', 4)
    return body, plan['plan_sha256']


def _job_authority(name, expected_sha, load, ctx, error):
    """Definition (hash-checked against the plan), authority, exception snapshot."""
    definition, doc = jobs._validate_registered_job(name, load, error)
    if doc['definition_sha256'] != expected_sha:
        raise error('Job ' + name + ' was re-registered since the plan was; revoke and redraft the plan', 4)
    authority = jobs._authority(definition, ctx['helper'], ctx['configured_nodes'], ctx['sha_file'], error)
    rules = load().get('job_exceptions', {}).get(name, [])
    return {'definition': definition, 'definition_sha256': doc['definition_sha256'], 'authority': authority,
            'exceptions': rules, 'exceptions_sha256': jobs._fingerprint(rules)}


# ------------------------------------------------------------------- journal

def _plans_root(config_dir, error):
    return jobs._private_dir(config_dir() / 'plans', error)


def _journal_path(root, plan_run_id):
    return root / (plan_run_id + '.json')


def _load_journal(root, plan_run_id, error):
    if not PLAN_RUN_ID.fullmatch(plan_run_id):
        raise error('Invalid plan run identifier', 2)
    path = _journal_path(root, plan_run_id)
    if not path.exists():
        raise error('No such plan run: ' + plan_run_id, 1)
    doc = jobs._read_json(path, error)
    if not isinstance(doc, dict) or doc.get('schema') != PLAN_RUN_SCHEMA or doc.get('plan_run_id') != plan_run_id:
        raise error('Plan journal schema or identity mismatch', 4)
    return doc


def _journal_fp(journal):
    """Fingerprint of a journal's decision-relevant content (not its log)."""
    return jobs._fingerprint({k: v for k, v in journal.items() if k not in {'events', 'updated_at', 'controller_pid'}})


def _event(journal, text):
    journal.setdefault('events', []).append({'at': dt.datetime.now(dt.timezone.utc).isoformat(), 'event': text})
    del journal['events'][:-MAX_EVENTS]


def _save(root, journal):
    journal['updated_at'] = dt.datetime.now(dt.timezone.utc).isoformat()
    jobs._atomic_write_json(_journal_path(root, journal['plan_run_id']), journal)


def _run_outcome(jobs_root, run_id, error):
    """What the job layer knows about one run: FINAL, RUNNING, ORPHANED, NONE."""
    if run_id is None:
        return 'NONE', None
    if jobs_root.is_dir() and (jobs_root / (run_id + '.json')).exists():
        return 'FINAL', jobs._run_record(jobs_root, run_id, error)
    if jobs_root.is_dir():
        record, state = jobs.inflight_state(jobs_root, run_id, error)
        if record is not None:
            return state, record
    return 'NONE', None


def _state_from_final(record):
    if record['status'] == 'EXITED' and record['child_rc'] == 0:
        exc = record.get('exceptions') or {}
        if exc.get('count') or exc.get('observation_complete') is False:
            return 'EXCEPTION'
        return 'DONE'
    return {'INTERRUPTED': 'INTERRUPTED', 'ABANDONED': 'ABANDONED'}.get(record['status'], 'FAILED')


def _reconcile(journal, config_dir, error, plan_lock_held):
    """Bring a journal whose controller died up to date with the job records.

    Returns a list of run ids that are still open (RUNNING or ORPHANED) and
    must be closed with `job stop` before the plan can move.
    """
    jobs_root = config_dir() / 'jobs'
    open_runs = []
    for step in journal['steps']:
        for field, run_field in (('state', 'run_ids'), ('undo_state', 'undo_run_ids')):
            if step.get(field) != 'RUNNING':
                continue
            run_id = step[run_field][-1] if step.get(run_field) else None
            kind, record = _run_outcome(jobs_root, run_id, error)
            if kind == 'FINAL':
                step[field] = _state_from_final(record)
                step['last_rc' if field == 'state' else 'undo_last_rc'] = record['child_rc']
                _event(journal, 'reconciled step ' + str(step['index']) + ' ' + field + ' from run record ' + run_id)
            elif kind in {'RUNNING', 'ORPHANED'}:
                open_runs.append((run_id, kind))
            elif not plan_lock_held:
                # Marked RUNNING but the job layer never opened a record:
                # the controller died before launch.  Nothing ran.
                step[field] = 'NOT_STARTED'
                _event(journal, 'step ' + str(step['index']) + ' ' + field + ' marked NOT_STARTED: no run record exists')
    if journal['status'] in OPEN_PLAN and not plan_lock_held:
        journal['status'] = 'INTERRUPTED' if journal['status'] == 'RUNNING' else 'ROLLBACK_INTERRUPTED'
        _event(journal, 'controller found dead; plan marked ' + journal['status'])
    return open_runs


# --------------------------------------------------------------- read-only

def _print_journal(journal, open_runs, lock_held):
    print('PLAN_RUN=' + journal['plan_run_id'] + ' PLAN=' + journal['plan']['name'] +
          ' PLAN_SHA256=' + journal['plan_sha256'])
    print('PLAN_STATE=' + journal['status'] + ' CONTROLLER=' + ('ALIVE' if lock_held else 'NONE'))
    for step in journal['steps']:
        print('STEP ' + str(step['index'] + 1) + ' job=' + step['job'] + ' state=' + step['state'] +
              ' run=' + (step['run_ids'][-1] if step['run_ids'] else '-') + ' rc=' + str(step.get('last_rc')) +
              ' undo=' + (step['undo'] or 'noundo') + ' undo_state=' + str(step.get('undo_state') or '-') +
              ' undo_run=' + (step['undo_run_ids'][-1] if step['undo_run_ids'] else '-'))
    for run_id, kind in open_runs:
        print('OPEN_RUN=' + run_id + ' state=' + kind)
        if kind == 'ORPHANED':
            print('NEXT=Computer job stop ' + run_id)


def _next_hints(journal):
    status = journal['status']
    pid = journal['plan_run_id']
    if status in {'FAILED', 'INTERRUPTED', 'BLOCKED'}:
        print('NEXT=Computer job plan resume ' + pid + '   (re-run from the first unfinished step)')
        print('NEXT=Computer job plan rollback ' + pid + '   (undo attempted steps, newest first)')
    elif status in {'ROLLBACK_FAILED', 'ROLLBACK_INTERRUPTED'}:
        print('NEXT=Computer job plan rollback ' + pid + '   (continue the rollback)')
    elif status == 'COMPLETED':
        print('NEXT=Computer job plan rollback ' + pid + '   (only if the completed change must be undone)')


def plan_status(plan_run_id, config_dir, error, json_mode=False):
    root = _plans_root(config_dir, error)
    journal = _load_journal(root, plan_run_id, error)
    held = jobs.lock_held(root / (plan_run_id + '.lock'))
    open_runs = _reconcile(journal, config_dir, error, held)   # evaluated, not saved: read-only
    if json_mode:
        print(json.dumps({'journal': journal, 'controller_alive': held,
                          'open_runs': [{'run_id': r, 'state': k} for r, k in open_runs]}, sort_keys=True))
    else:
        _print_journal(journal, open_runs, held)
        if not held:
            _next_hints(journal)
    if held or journal['status'] in {'COMPLETED', 'ROLLED_BACK'}:
        return 0
    return 3


# ------------------------------------------------------------- the handler

PLAN_HELP = (
    "DRAFT: Computer 'job plan draft NAME step JOB undo UNDO_JOB step JOB2 noundo ...' (preview), then Computer confirm TOKEN",
    'RULES: every step names a registered job and either a registered undo job or noundo; 1..16 steps; plans are immutable',
    'INSPECT: Computer job plan list | job plan show NAME | job plan runs NAME',
    'RUN: Computer job plan run NAME (preview of every step command), then Computer confirm TOKEN',
    'STATUS: Computer job plan status PLAN_RUN_ID (works after the controller was killed)',
    'RESUME: Computer job plan resume PLAN_RUN_ID (preview), then Computer confirm TOKEN',
    'ROLLBACK: Computer job plan rollback PLAN_RUN_ID (preview), then Computer confirm TOKEN',
    'REVOKE: Computer job plan revoke NAME (preview), then Computer confirm TOKEN',
    'POLICY: Computer job plan policy NAME preauthorised (preview, then confirm; needs a preauthorised grant on every step and undo job) | manual (at once)',
    'UNATTENDED: with a valid plan grant, Computer job plan run NAME runs at once; resume and rollback still preview',
    'An interrupted step is never assumed finished. Close an orphaned step with Computer job stop RUN_ID first.',
)


def plan_grant_state(name, load, ctx, error):
    """(valid, parts) for a plan's preauthorised grant: plan hash, then every step and undo job's own grant."""
    policy = load().get('plan_policies', {}).get(name)
    if not policy or policy.get('mode') != 'preauthorised':
        return False, ['no preauthorised plan grant']
    parts = []
    try:
        body, sha = _registered_plan(name, load, error)
    except error as exc:
        return False, ['plan: ' + str(exc)]
    if sha != policy.get('plan_sha256'):
        parts.append('plan')
    parts += _ungranted_jobs(body, load, ctx, error)
    return not parts, parts


def _ungranted_jobs(body, load, ctx, error):
    missing = []
    for step in body['steps']:
        for key in ('job', 'undo'):
            if step[key] is None:
                continue
            valid, why = jobs.preauth_state(step[key], load, ctx['helper'], ctx['configured_nodes'], ctx['sha_file'], error)[:2]
            if not valid:
                missing.append(step[key] + ' (' + '; '.join(why) + ')')
    return missing


def handle(text, load, create, error, helper, configured_nodes, sha_file, config_dir, save=None):
    ctx = {'helper': helper, 'configured_nodes': configured_nodes, 'sha_file': sha_file}
    json_mode = text.casefold().startswith('--json ')
    if json_mode:
        text = text[7:].strip()
    low = text.casefold()
    if low in {'job plan help', 'job plans help', 'job plan', 'job plans'}:
        for line in PLAN_HELP:
            print(line)
        return 0
    if low in {'job plan list', 'job plans list', 'job plans'}:
        for name, plan in sorted(load().get('job_plans', {}).items()):
            print('PLAN name=' + name + ' steps=' + ' '.join(
                s['job'] + ':' + (s['undo'] or 'noundo') for s in plan['steps']) + ' sha256=' + plan['plan_sha256'])
        return 0
    m = re.fullmatch(r'job\s+plan\s+show\s+([a-z][a-z0-9_-]{0,39})', text, re.I)
    if m:
        body, sha = _registered_plan(m.group(1).casefold(), load, error)
        print('PLAN_DEFINITION=' + json.dumps(body, sort_keys=True))
        print('PLAN_SHA256=' + sha)
        return 0
    m = re.fullmatch(r'job\s+plan\s+runs\s+([a-z][a-z0-9_-]{0,39})', text, re.I)
    if m:
        name = m.group(1).casefold()
        root = _plans_root(config_dir, error)
        rows = []
        for entry in sorted(root.glob('computer-plan-' + name + '-*.json')):
            run_id = entry.name[:-5]
            if PLAN_RUN_ID.fullmatch(run_id) and PLAN_RUN_ID.fullmatch(run_id).group(1) == name:
                j = _load_journal(root, run_id, error)
                rows.append((j.get('created_at', ''), run_id, j['status']))
        for created, run_id, status in sorted(rows, reverse=True):
            print('PLAN_RUN=' + run_id + ' status=' + status + ' created_at=' + created)
        return 0 if rows else 1
    m = re.fullmatch(r'job\s+plan\s+status\s+(\S+)', text, re.I)
    if m:
        return plan_status(m.group(1), config_dir, error, json_mode)
    if low.startswith('job plan draft '):
        return _draft(text, load, create, error, ctx)
    m = re.fullmatch(r'job\s+plan\s+revoke\s+([a-z][a-z0-9_-]{0,39})', text, re.I)
    if m:
        name = m.group(1).casefold()
        body, sha = _registered_plan(name, load, error)
        token = create({'schema': 'scotty.computer.pending/1', 'intent': 'PLAN_REVOKE', 'created_at': time.time(),
                        'plan': body, 'plan_sha256': sha})
        print('PLAN_REVOKE_PREVIEW name=' + name + ' NOT REVOKED (existing plan run journals are kept)')
        print('Computer confirm ' + token)
        return 3
    m = re.fullmatch(r'job\s+plan\s+policy\s+([a-z][a-z0-9_-]{0,39})\s+(preauthorised|manual)', text, re.I)
    if m:
        name, mode = m.group(1).casefold(), m.group(2).casefold()
        body, sha = _registered_plan(name, load, error)
        if mode == 'manual':
            state = load()
            prior = state.setdefault('plan_policies', {}).pop(name, None)
            if save is None:
                raise error('Plan policy change needs the state writer', 4)
            save(state)
            jobs._journal(config_dir, {'action': 'PLAN_REVOKE', 'plan': name, 'grant_id': (prior or {}).get('grant_id')}, error)
            print('PLAN_POLICY_APPLIED name=' + name + ' mode=manual' + (' revoked grant=' + str(prior.get('grant_id')) if prior else ' (was manual)'))
            return 0
        print('PLAN_POLICY_PREVIEW name=' + name + ' mode=preauthorised NOT CHANGED')
        print('PLAN_SHA256=' + sha)
        missing = _ungranted_jobs(body, load, ctx, error)
        for i, step in enumerate(body['steps']):
            print('STEP ' + str(i + 1) + ' DO=' + step['job'] + ' UNDO=' + (step['undo'] or 'noundo'))
        if missing:
            for item in missing:
                print('CHECK grant FAIL ' + item)
            raise error('Every step and undo job needs a valid preauthorised grant first: ' + ', '.join(missing), 4)
        print('CHECK grant PASS every step and undo job holds a valid preauthorised grant')
        print('POLICY_SCOPE=job plan run without a per-run token while the plan and every grant are unchanged; resume and rollback still preview')
        token = create({'schema': 'scotty.computer.pending/1', 'intent': 'PLAN_POLICY', 'created_at': time.time(),
                        'plan': body, 'plan_sha256': sha})
        print('Computer confirm ' + token)
        return 3
    m = re.fullmatch(r'job\s+plan\s+run\s+([a-z][a-z0-9_-]{0,39})', text, re.I)
    if m:
        name = m.group(1).casefold()
        if load().get('plan_policies', {}).get(name, {}).get('mode') == 'preauthorised':
            valid, parts = plan_grant_state(name, load, ctx, error)
            if not valid:
                print('POLICY_BINDING_CHANGED plan=' + name + ' part=' + '; '.join(parts))
                raise error('POLICY_BINDING_CHANGED part=' + '; '.join(parts) + ': no execution; Tom grants again', 4)
            if save is None:
                raise error('Unattended plan run needs the state writer', 4)
            doc = _run_doc(name, load, error, ctx, config_dir)
            print('PLAN_POLICY_RUN plan=' + name + ' policy=preauthorised grant=' + str(load()['plan_policies'][name].get('grant_id')), flush=True)
            return confirm(doc, load, save, error, helper, configured_nodes, sha_file, config_dir, policy='preauthorised-plan')
        return _run_preview(name, load, create, error, ctx, config_dir)
    m = re.fullmatch(r'job\s+plan\s+resume\s+(\S+)', text, re.I)
    if m:
        return _resume_preview(m.group(1), load, create, error, ctx, config_dir)
    m = re.fullmatch(r'job\s+plan\s+rollback\s+(\S+)', text, re.I)
    if m:
        return _rollback_preview(m.group(1), load, create, error, ctx, config_dir)
    raise error('Use Computer job plan help for the plan grammar', 2)


def _draft(text, load, create, error, ctx):
    name, steps = _parse_draft(text, error)
    if name in load().get('job_plans', {}):
        raise error('Plan name already registered; plans are immutable (choose a new name)', 4)
    bound = _bind_steps(steps, load, error)
    body = {'name': name, 'steps': bound}
    print('PLAN_DRAFT name=' + name + ' NOT REGISTERED; NOTHING EXECUTED')
    for i, step in enumerate(bound):
        for key in ('job', 'undo'):
            if step[key] is None:
                print('STEP ' + str(i + 1) + ' UNDO=noundo (declared: nothing to undo for this step)')
                continue
            info = _job_authority(step[key], step[key + '_sha256'], load, ctx, error)
            label = 'DO' if key == 'job' else 'UNDO'
            print('STEP ' + str(i + 1) + ' ' + label + '=' + step[key] + ' COMMAND=' +
                  ' '.join(jobs._actual_argv(info['definition'], info['authority'], '<RUN_JOB_ID>')))
    token = create({'schema': 'scotty.computer.pending/1', 'intent': 'PLAN_ACTIVATE', 'created_at': time.time(),
                    'plan': body, 'plan_sha256': jobs._fingerprint(body)})
    print('PLAN_SHA256=' + jobs._fingerprint(body))
    print('Registering a plan runs nothing; each plan run is previewed and confirmed separately.')
    print('NOT REGISTERED until: Computer confirm ' + token)
    return 3


def _preview_steps(label, items, load, error, ctx, plan_run_id, warn=None):
    """Show exactly what will execute; return the bound authority list."""
    bound = []
    for index, key, name, sha in items:
        info = _job_authority(name, sha, load, ctx, error)
        jid = 'computer-job-' + name + '-' + secrets.token_hex(8)
        info.update({'index': index, 'role': key, 'job': name, 'run_id': jid})
        print(label + ' STEP ' + str(index + 1) + ' ' + ('DO' if key == 'job' else 'UNDO') + '=' + name +
              ' RUN_ID=' + jid)
        print('  COMMAND=' + ' '.join(jobs._actual_argv(info['definition'], info['authority'], jid)))
        print('  WORKDIR=' + (info['definition']['cwd'] or '(inherited)') + ' TIMEOUT_SECONDS=' +
              str(info['definition']['timeout']) + ' TARGET=' + (info['definition']['node'] or 'local'))
        if warn and index in warn:
            print('  WARNING=' + warn[index])
        bound.append(info)
    return bound


def _run_doc(name, load, error, ctx, config_dir):
    """The same bound plan-run record a preview builds, for an unattended (granted) run."""
    body, sha = _registered_plan(name, load, error)
    _plans_root(config_dir, error)
    plan_run_id = 'computer-plan-' + name + '-' + secrets.token_hex(8)
    print('PLAN_RUN plan=' + name + ' plan_run=' + plan_run_id)
    items = [(i, 'job', s['job'], s['job_sha256']) for i, s in enumerate(body['steps'])]
    bound = _preview_steps('RUN', items, load, error, ctx, plan_run_id)
    return {'schema': 'scotty.computer.pending/1', 'intent': 'PLAN_EXECUTE', 'created_at': time.time(),
            'mode': 'run', 'plan': body, 'plan_sha256': sha, 'plan_run_id': plan_run_id,
            'journal_sha256': None, 'steps': bound}


def _run_preview(name, load, create, error, ctx, config_dir):
    body, sha = _registered_plan(name, load, error)
    _plans_root(config_dir, error)
    plan_run_id = 'computer-plan-' + name + '-' + secrets.token_hex(8)
    print('PLAN_RUN_PREVIEW plan=' + name + ' plan_run=' + plan_run_id + ' NOT EXECUTED')
    items = [(i, 'job', s['job'], s['job_sha256']) for i, s in enumerate(body['steps'])]
    bound = _preview_steps('RUN', items, load, error, ctx, plan_run_id)
    token = create({'schema': 'scotty.computer.pending/1', 'intent': 'PLAN_EXECUTE', 'created_at': time.time(),
                    'mode': 'run', 'plan': body, 'plan_sha256': sha, 'plan_run_id': plan_run_id,
                    'journal_sha256': None, 'steps': bound})
    print('Steps run in order and stop at the first failure. The journal records each step before it starts.')
    print('CONFIRM_PLAN=Computer confirm ' + token)
    return 3


def _blocked_by_open_runs(open_runs, error):
    if open_runs:
        for run_id, kind in open_runs:
            print('OPEN_RUN=' + run_id + ' state=' + kind + (' NEXT=Computer job stop ' + run_id if kind == 'ORPHANED' else ''))
        raise error('A step run is still open; close it (Computer job stop RUN_ID) before the plan can move', 4)


def _locked_journal(plan_run_id, error, config_dir):
    root = _plans_root(config_dir, error)
    journal = _load_journal(root, plan_run_id, error)
    if jobs.lock_held(root / (plan_run_id + '.lock')):
        raise error('This plan run\'s controller is alive; it is still running', 4)
    return root, journal


def _resume_preview(plan_run_id, load, create, error, ctx, config_dir):
    root, journal = _locked_journal(plan_run_id, error, config_dir)
    open_runs = _reconcile(journal, config_dir, error, False)
    _blocked_by_open_runs(open_runs, error)
    if journal['status'] not in {'FAILED', 'INTERRUPTED', 'BLOCKED'}:
        raise error('Plan run is ' + journal['status'] + '; resume is only for FAILED, INTERRUPTED or BLOCKED runs', 4)
    body, sha = _registered_plan(journal['plan']['name'], load, error)
    if sha != journal['plan_sha256']:
        raise error('Plan registration changed since this run started', 4)
    first = next((i for i, s in enumerate(journal['steps']) if s['state'] != 'DONE'), None)
    if first is None:
        raise error('Every step is already DONE; nothing to resume', 4)
    warn = {}
    if journal['steps'][first]['state'] in {'FAILED', 'EXCEPTION', 'INTERRUPTED', 'ABANDONED'}:
        warn[first] = ('this step was attempted before (' + journal['steps'][first]['state'] +
                       ') and is run again from its beginning; Computer cannot know what the earlier attempt changed')
    print('PLAN_RESUME_PREVIEW plan_run=' + plan_run_id + ' from STEP ' + str(first + 1) + ' NOT EXECUTED')
    items = [(i, 'job', s['job'], s['job_sha256']) for i, s in enumerate(journal['steps']) if i >= first]
    bound = _preview_steps('RESUME', items, load, error, ctx, plan_run_id, warn)
    token = create({'schema': 'scotty.computer.pending/1', 'intent': 'PLAN_EXECUTE', 'created_at': time.time(),
                    'mode': 'resume', 'plan': body, 'plan_sha256': sha, 'plan_run_id': plan_run_id,
                    'journal_sha256': _journal_fp(journal), 'steps': bound})
    print('CONFIRM_PLAN=Computer confirm ' + token)
    return 3


def _rollback_preview(plan_run_id, load, create, error, ctx, config_dir):
    root, journal = _locked_journal(plan_run_id, error, config_dir)
    open_runs = _reconcile(journal, config_dir, error, False)
    _blocked_by_open_runs(open_runs, error)
    if journal['status'] == 'ROLLED_BACK':
        print('PLAN_RUN=' + plan_run_id + ' already ROLLED_BACK; nothing to undo')
        return 0
    body, sha = _registered_plan(journal['plan']['name'], load, error)
    if sha != journal['plan_sha256']:
        raise error('Plan registration changed since this run started', 4)
    items, skipped = [], []
    for step in reversed(journal['steps']):
        if step['state'] not in ATTEMPTED or step.get('undo_state') == 'DONE':
            continue
        if step['undo'] is None:
            skipped.append(step)
            continue
        items.append((step['index'], 'undo', step['undo'], step['undo_sha256']))
    print('PLAN_ROLLBACK_PREVIEW plan_run=' + plan_run_id + ' NOT EXECUTED')
    for step in skipped:
        print('SKIP STEP ' + str(step['index'] + 1) + ' job=' + step['job'] + ' state=' + step['state'] + ' (registered noundo)')
    if not items:
        print('Nothing to undo: no attempted step has an outstanding undo job')
        return 0
    bound = _preview_steps('UNDO', items, load, error, ctx, plan_run_id)
    print('Undo jobs run newest step first and stop at the first failure; a failed or interrupted step is undone too, since it may have changed something.')
    token = create({'schema': 'scotty.computer.pending/1', 'intent': 'PLAN_ROLLBACK', 'created_at': time.time(),
                    'plan': body, 'plan_sha256': sha, 'plan_run_id': plan_run_id,
                    'journal_sha256': _journal_fp(journal), 'steps': bound})
    print('CONFIRM_ROLLBACK=Computer confirm ' + token)
    return 3


# ------------------------------------------------------------- confirmation

def _new_journal(doc):
    now = dt.datetime.now(dt.timezone.utc).isoformat()
    steps = [{'index': i, 'job': s['job'], 'job_sha256': s['job_sha256'], 'undo': s['undo'],
              'undo_sha256': s['undo_sha256'], 'state': 'PENDING', 'run_ids': [], 'last_rc': None,
              'undo_state': None, 'undo_run_ids': [], 'undo_last_rc': None}
             for i, s in enumerate(doc['plan']['steps'])]
    return {'schema': PLAN_RUN_SCHEMA, 'plan_run_id': doc['plan_run_id'], 'plan': doc['plan'],
            'plan_sha256': doc['plan_sha256'], 'status': 'RUNNING', 'created_at': now,
            'controller_pid': os.getpid(), 'steps': steps, 'events': []}


def _execute_one(info, load, save, error, ctx, config_dir, plan_run_id, policy=False):
    pending = {'schema': 'scotty.computer.pending/1', 'intent': 'JOB_EXECUTE', 'created_at': time.time(),
               'definition': info['definition'], 'definition_sha256': info['definition_sha256'],
               'authority': info['authority'], 'run_id': info['run_id'],
               'exceptions': info['exceptions'], 'exceptions_sha256': info['exceptions_sha256']}
    return jobs.confirm(pending, load, save, error, ctx['helper'], ctx['configured_nodes'], ctx['sha_file'],
                        config_dir, reused_policy=policy, plan_run_id=plan_run_id)


def _drive(doc, journal, root, load, save, error, ctx, config_dir, rollback, policy=False):
    """Run the previewed steps in order, journalling around each one."""
    state_key, runs_key, rc_key = (('undo_state', 'undo_run_ids', 'undo_last_rc') if rollback
                                   else ('state', 'run_ids', 'last_rc'))
    failed_status = 'ROLLBACK_FAILED' if rollback else 'FAILED'
    for info in doc['steps']:
        step = journal['steps'][info['index']]
        step[state_key] = 'RUNNING'
        step[runs_key].append(info['run_id'])
        _event(journal, ('undo of ' if rollback else '') + 'step ' + str(info['index'] + 1) + ' started run ' + info['run_id'])
        _save(root, journal)
        jobs._say('PLAN_STEP ' + str(info['index'] + 1) + (' UNDO=' if rollback else ' DO=') + info['job'] +
                  ' RUN_ID=' + info['run_id'])
        try:
            rc = _execute_one(info, load, save, error, ctx, config_dir, journal['plan_run_id'], policy)
        except jobs.ControllerInterrupted:
            kind, record = _run_outcome(config_dir() / 'jobs', info['run_id'], error)
            # Stopped before the job layer opened a record: nothing ran.
            step[state_key] = (_state_from_final(record) if kind == 'FINAL' else
                               'NOT_STARTED' if kind == 'NONE' else 'RUNNING')
            journal['status'] = 'ROLLBACK_INTERRUPTED' if rollback else 'INTERRUPTED'
            _event(journal, 'controller interrupted during step ' + str(info['index'] + 1))
            _save(root, journal)
            raise
        except Exception as exc:
            # Raised before launch (authority changed, receipts unwritable...).
            jobs_root = config_dir() / 'jobs'
            kind, record = _run_outcome(jobs_root, info['run_id'], error)
            step[state_key] = _state_from_final(record) if kind == 'FINAL' else ('BLOCKED' if kind == 'NONE' else 'RUNNING')
            journal['status'] = failed_status if rollback else 'BLOCKED'
            _event(journal, 'step ' + str(info['index'] + 1) + ' blocked: ' + str(exc))
            _save(root, journal)
            raise
        step[rc_key] = rc
        step[state_key] = 'DONE' if rc == 0 else ('EXCEPTION' if rc == 6 else 'FAILED')
        _event(journal, 'step ' + str(info['index'] + 1) + ' ' + step[state_key] + ' rc=' + str(rc))
        if rc != 0:
            journal['status'] = failed_status
            _save(root, journal)
            jobs._say('PLAN_STATE=' + journal['status'] + ' at STEP ' + str(info['index'] + 1) + ' (Computer rc=' + str(rc) + ')')
            _next_hints(journal)
            return rc
        _save(root, journal)
    journal['status'] = 'ROLLED_BACK' if rollback else 'COMPLETED'
    _event(journal, 'plan ' + journal['status'])
    _save(root, journal)
    jobs._say('PLAN_STATE=' + journal['status'] + ' plan_run=' + journal['plan_run_id'])
    jobs._say('PLAN_STATUS_COMMAND=Computer job plan status ' + journal['plan_run_id'])
    return 0


def confirm(doc, load, save, error, helper, configured_nodes, sha_file, config_dir, policy=False):
    ctx = {'helper': helper, 'configured_nodes': configured_nodes, 'sha_file': sha_file}
    intent = doc.get('intent')
    if jobs._fingerprint(doc.get('plan')) != doc.get('plan_sha256'):
        raise error('Plan changed since preview', 4)
    name = doc['plan']['name']
    if intent == 'PLAN_POLICY':
        _, sha = _registered_plan(name, load, error)
        if sha != doc['plan_sha256']:
            raise error('Plan registration changed since policy preview', 4)
        missing = _ungranted_jobs(doc['plan'], load, ctx, error)
        if missing:
            raise error('Every step and undo job needs a valid preauthorised grant first: ' + ', '.join(missing), 4)
        state = load()
        grant_id = 'grant-' + secrets.token_hex(8)
        state.setdefault('plan_policies', {})[name] = {
            'mode': 'preauthorised', 'grant_id': grant_id, 'plan_sha256': sha, 'approved_at': time.time(),
            'approved_iso': dt.datetime.now(dt.timezone.utc).isoformat(), 'approved_by': jobs._who()}
        save(state)
        jobs._journal(config_dir, {'action': 'PLAN_GRANT', 'plan': name, 'grant_id': grant_id, 'plan_sha256': sha}, error)
        print('PLAN_POLICY_APPLIED name=' + name + ' mode=preauthorised grant=' + grant_id)
        return 0
    if intent == 'PLAN_ACTIVATE':
        state = load()
        plans = state.setdefault('job_plans', {})
        if name in plans:
            raise error('Plan name already registered', 4)
        if _bind_steps(doc['plan']['steps'], load, error) != doc['plan']['steps']:
            raise error('A job in the plan changed since the preview; draft again', 4)
        plans[name] = {**doc['plan'], 'plan_sha256': doc['plan_sha256'], 'registered_at': time.time()}
        save(state)
        print('PLAN_REGISTERED name=' + name + ' sha256=' + doc['plan_sha256'])
        print('To preview a run: Computer job plan run ' + name)
        return 0
    if intent == 'PLAN_REVOKE':
        state = load()
        current = state.get('job_plans', {}).get(name)
        if not current or current.get('plan_sha256') != doc['plan_sha256']:
            raise error('Plan registration changed since revocation preview', 4)
        del state['job_plans'][name]
        save(state)
        print('PLAN_REVOKED name=' + name)
        return 0
    if intent not in {'PLAN_EXECUTE', 'PLAN_ROLLBACK'}:
        raise error('Unsupported plan pending intent', 4)
    plan_run_id = doc.get('plan_run_id', '')
    if not PLAN_RUN_ID.fullmatch(plan_run_id):
        raise error('Invalid recorded plan run id', 4)
    _, sha = _registered_plan(name, load, error)
    if sha != doc['plan_sha256']:
        raise error('Plan registration changed since preview', 4)
    if os.environ.get('COMPUTER_DRY_RUN') == '1':
        raise error('Plan runs are not simulated: a dry run would journal unexecuted steps as DONE', 4)
    root = _plans_root(config_dir, error)
    lock_fd = jobs.hold_lock(root / (plan_run_id + '.lock'), error)
    try:
        if doc.get('mode') == 'run' and intent == 'PLAN_EXECUTE':
            if _journal_path(root, plan_run_id).exists():
                raise error('Plan run journal already exists', 4)
            journal = _new_journal(doc)
            _event(journal, 'plan run confirmed')
        else:
            journal = _load_journal(root, plan_run_id, error)
            _reconcile(journal, config_dir, error, False)
            if _journal_fp(journal) != doc.get('journal_sha256'):
                raise error('Plan journal changed since preview; preview again', 4)
            journal['status'] = 'ROLLING_BACK' if intent == 'PLAN_ROLLBACK' else 'RUNNING'
            journal['controller_pid'] = os.getpid()
            _event(journal, ('rollback' if intent == 'PLAN_ROLLBACK' else 'resume') + ' confirmed')
        _save(root, journal)
        print(('PLAN_ROLLBACK' if intent == 'PLAN_ROLLBACK' else 'PLAN_EXECUTE') + ' plan=' + name + ' plan_run=' + plan_run_id, flush=True)
        with jobs.interruptible():
            try:
                return _drive(doc, journal, root, load, save, error, ctx, config_dir, intent == 'PLAN_ROLLBACK',
                              policy if intent == 'PLAN_EXECUTE' else False)
            except jobs.ControllerInterrupted:
                with jobs.signals_ignored():
                    if journal['status'] in OPEN_PLAN:
                        # Stopped between steps: nothing is running.
                        journal['status'] = 'ROLLBACK_INTERRUPTED' if intent == 'PLAN_ROLLBACK' else 'INTERRUPTED'
                        _event(journal, 'controller interrupted between steps')
                        _save(root, journal)
                raise
    finally:
        os.close(lock_fd)
