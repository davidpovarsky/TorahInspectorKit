import pathlib, subprocess, json, datetime, hashlib, time, os, fcntl, shutil, tarfile, io, re, traceback, xml.etree.ElementTree as ET
root=pathlib.Path('/Users/m1/builds/pro02-torah-20261202')
workspace=root/'Hanlin/Packages/HanlinExternalBridge'
checkout=root/'BridgeHosts'
scratch=root/'.build-hanlin'
prefix='bridge-host-native-r4'
expected='64965b65c9be72a03973ff7472d585abeb09b4b4'
trees={'Packages/HanlinAgentSDK':'edc841df0824a315596532302c3b7f62e632d8b6','Packages/HanlinPlatform':'646605449ced5f9261769d809477c7d339dffd47','Packages/HanlinExternalBridge':'314f8f96b0f1f8e2091b078c6b1747395b8518c5'}
record={'source_sha':expected,'source_tree':'66b7e59caa37bb2e6fb674d240dd0b17d0741ab0','package_trees':trees,'started':datetime.datetime.now(datetime.timezone.utc).isoformat(),'phases':[],'scope':'Eight NEW HanlinBridgeHostSceneTests only; exact nested original package composition; no full root SDK, App, Simulator, model, account, device or deployment acceptance.'}
record['prior_attempts']=[{'path':str(root/('bridge-host-native-'+p+'-result.json')),'sha256':hashlib.sha256((root/('bridge-host-native-'+p+'-result.json')).read_bytes()).hexdigest()} for p in ['r1','r2','r3']]
record['repair']='Three required async closures extracted to locals; original production and all assertions unchanged. R2 frontend assertion recordArgumentList at test line147; zero tests.'
code=1; lock=None; active=workspace/'.storage-active'; owned_active=False; before=None; lock_before=None
def utc(): return datetime.datetime.now(datetime.timezone.utc).isoformat()
def sha(b): return hashlib.sha256(b).hexdigest()
def g(*args): return subprocess.check_output(['git','-C',str(checkout),*args],text=True).strip()
def processes():
    return [s[:500] for s in subprocess.check_output(['ps','-axo','pid,ppid,etime,comm'],text=True).splitlines() if any(x in s for x in ['xcodebuild','swift-frontend','swift-test','swift-build','clang','rustc','cargo'])]
def snapshot(names):
    return {n:sha((root/'Hanlin'/n).read_bytes()) for n in names}
try:
    assert g('rev-parse','HEAD')==expected
    for p,t in trees.items(): assert g('rev-parse',expected+':'+p)==t,p
    payload=subprocess.check_output(['git','-C',str(checkout),'archive','--format=tar',expected,*trees])
    expected_inputs={}
    with tarfile.open(fileobj=io.BytesIO(payload)) as archive:
        for item in archive.getmembers():
            if item.isdir(): continue
            assert item.isfile() and not item.name.startswith('/') and '..' not in pathlib.Path(item.name).parts,item.name
            expected_inputs[item.name]=sha(archive.extractfile(item).read())
    before=snapshot(expected_inputs)
    assert before==expected_inputs,'source composition differs from immutable original tree'
    test_file=workspace/'Tests/HanlinExternalBridgeTests/HanlinBridgeHostSceneTests.swift'
    methods=re.findall(r'@Test\s+func\s+(\w+)\s*\(',test_file.read_text())
    assert len(methods)==8,methods
    record['expected_test_methods']=methods
    record['source_inputs']=len(before)
    (root/(prefix+'-input.json')).write_text(json.dumps(before,indent=2)+'\n')
    resolved=workspace/'Package.resolved'
    lock_before=resolved.read_bytes()
    assert sha(lock_before)=='543da4b8e9fe589c8d071fa3599d30034cb39bd57e839ba6130f754cdad701ca'
    pins_before=json.loads(lock_before)['pins']
    plan=json.loads(subprocess.check_output(['mac-storage','plan','--workspace',str(workspace),'--project','HanlinBridgeHostScene','--profile','swiftpm-pro02'],text=True))
    assert plan['workspace_lock_key']=='7a4dc95fcc4a467de3a3b068.workspace.lock'
    record['plan']=plan
    lock=pathlib.Path('/Users/m1/.local/state/mac-storage/locks',plan['workspace_lock_key']).open('a')
    fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
    need=512*1024**2; margin=2*1024**3
    free=shutil.disk_usage(root).free
    record.update({'free_bytes':free,'incremental_estimate_bytes':need,'margin_bytes':margin,'scratch_bytes_before':int(subprocess.check_output(['du','-sk',str(scratch)],text=True).split()[0])*1024,'other_native_processes':processes(),'memory_pressure':subprocess.check_output(['memory_pressure'],text=True)[-1600:]})
    assert free>=need+margin,'warm incremental estimate cannot fit'
    assert not record['other_native_processes'],'another native compiler appeared before admission'
    record['swift_version']=subprocess.check_output(['swift','--version'],text=True).strip()
    with active.open('x') as stream: stream.write('PRO02 sole focused host boundary8; jobs1; '+utc()+'\n')
    owned_active=True
    env=os.environ.copy(); env['GIT_TERMINAL_PROMPT']='0'
    command=['swift','test','--package-path',str(workspace),'--scratch-path',str(scratch),'--cache-path','/Users/m1/Library/Caches/org.swift.swiftpm','--force-resolved-versions','--jobs','1','--filter','HanlinBridgeHostSceneTests','--xunit-output',str(root/(prefix+'-tests.xml'))]
    record['command']=command
    (root/(prefix+'-launch.json')).write_text(json.dumps(record,indent=2)+'\n')
    log=root/(prefix+'-tests.log'); start=time.monotonic()
    with log.open('wb') as stream:
        process=subprocess.Popen(command,env=env,stdout=stream,stderr=subprocess.STDOUT)
        while True:
            try:
                code=process.wait(timeout=5)
                break
            except subprocess.TimeoutExpired:
                if shutil.disk_usage(root).free<margin:
                    record['own_process_stopped_for_disk_margin']=True
                    process.terminate(); code=process.wait(timeout=30); break
                if time.monotonic()-start>900:
                    record['own_process_stopped_for_finite_time_limit']=True
                    process.terminate(); code=process.wait(timeout=30); break
    record['phases'].append({'phase':'new-host8','started':record['started'],'seconds':time.monotonic()-start,'exit':code,'log':str(log),'log_sha256':sha(log.read_bytes())})
    record['resolved_before_sha256']=sha(lock_before)
    record['resolved_after_sha256']=sha(resolved.read_bytes())
    record['resolved_pins_unchanged']=pins_before==json.loads(resolved.read_bytes()).get('pins')
    assert record['resolved_pins_unchanged'],'dependency pin changed'
    xml=root/(prefix+'-tests.xml')
    if xml.exists():
        doc=ET.parse(xml)
        cases=doc.findall('.//testcase')
        record['xunit']={'sha256':sha(xml.read_bytes()),'test_count':len(cases),'cases':[{'name':a.get('name'),'classname':a.get('classname'),'failure':a.find('failure') is not None,'error':a.find('error') is not None,'skipped':a.find('skipped') is not None} for a in cases]}
    record['scratch_bytes_after']=int(subprocess.check_output(['du','-sk',str(scratch)],text=True).split()[0])*1024
except BaseException as error:
    record['runner_error']=repr(error);record['traceback']=traceback.format_exc()
    if code==0: code=97
finally:
    if before is not None:
        try:
            after=snapshot(before)
            record['source_inputs_unchanged']=before==after
            record['changed_inputs']=[p for p in set(before)|set(after) if before.get(p)!=after.get(p)]
            if before!=after: code=96
        except BaseException as error: record['snapshot_error']=repr(error);code=96
    if owned_active: active.unlink(missing_ok=True)
    if lock is not None: lock.close()
    record.update({'completed':utc(),'exit':code,'free_bytes_after':shutil.disk_usage(root).free,'own_marker_removed':not active.exists()})
    (root/(prefix+'-result.json')).write_text(json.dumps(record,indent=2)+'\n')
    print(json.dumps(record),flush=True)
raise SystemExit(code)
