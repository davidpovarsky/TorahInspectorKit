import pathlib,subprocess,json,datetime,hashlib,time,os,fcntl,shutil
root=pathlib.Path('/Users/m1/builds/pro02-torah-20261202');workspace=root/'Maktabah'
expected='f09c1c68a26b95e036b2bf380025c2c74d872db2'
g=['git','-C',str(workspace)]
assert subprocess.check_output(g+['rev-parse','HEAD'],text=True).strip()==expected
assert not subprocess.check_output(g+['status','--porcelain','--untracked-files=no'],text=True).strip()
plan=json.loads(subprocess.check_output(['mac-storage','plan','--workspace',str(workspace),'--project','OtzariaSharedCorpus','--profile','swiftpm-pro02'],text=True))
lock=pathlib.Path('/Users/m1/.local/state/mac-storage/locks',plan['workspace_lock_key']).open('a')
fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
need=3*1024**3;margin=2*1024**3;free=shutil.disk_usage(root).free
assert free>=need+margin,'incremental_estimate_cannot_fit'
prefix='maktabah-native-r1'
active=workspace/'.storage-active'
assert not active.exists(),'existing_owner_marker'
known=json.loads((root/'hanlin-native-r1-input.json').read_text())
for name,value in known.items():
 if name.startswith('TorahInspectorKit/'):assert hashlib.sha256((root/name).read_bytes()).hexdigest()==value
def snapshot():
 result={}
 for rel in subprocess.check_output(g+['ls-files','-z']).split(b'\0'):
  if not rel:continue
  f=workspace/os.fsdecode(rel)
  if f.is_file():result[str(f.relative_to(root))]=hashlib.sha256(f.read_bytes()).hexdigest()
 for f in (root/'TorahInspectorKit').rglob('*'):
  if f.is_file():result[str(f.relative_to(root))]=hashlib.sha256(f.read_bytes()).hexdigest()
 return result
before=snapshot()
(root/(prefix+'-input.json')).write_text(json.dumps(before,indent=2)+'\n')
env=os.environ.copy();env['GIT_TERMINAL_PROMPT']='0';env['TORAH_INSPECTOR_KIT_ROOT']=str(root/'TorahInspectorKit')
env.pop('OTZARIA_ORIGINAL_ZAYIT_XCFRAMEWORK',None)
env.pop('OTZARIA_ZAYIT_TEST_CORPUS_ROOT',None)
command=['swift','test','--package-path',str(workspace),'--scratch-path',str(root/'.build-maktabah-corpus'),'--jobs','1','--filter','OtzariaSharedCorpusTests|OtzariaSharedZayitTests']
log=root/(prefix+'-tests.log')
record={'name':'OtzariaSharedCorpus and absent original Zayit artifact','source_sha':expected,'source_tree':subprocess.check_output(g+['rev-parse','HEAD^{tree}'],text=True).strip(),'kit_implementation':'968893c1eb902b7a78e227cb6df9aa26980f96f2','plan':plan,'runner':'SwiftPM direct with original plan and same workspace lock; installed manager build accepts xcodebuild arguments only','coordinator_story':'1221080957180910: original App terminal; compatible independent work permitted under actual capacity','free_bytes':free,'incremental_estimate_bytes':need,'margin_bytes':margin,'started':datetime.datetime.now(datetime.timezone.utc).isoformat(),'source_inputs':len(before),'platform':subprocess.check_output(['swift','--version'],text=True).strip(),'other_native_processes':[x for x in subprocess.check_output(['ps','-axo','pid,ppid,%cpu,%mem,etime,comm'],text=True).splitlines() if any(t in x for t in ['xcodebuild','swift-frontend','swift-test','swift-build','clang','rustc','cargo'])],'command':command,'phases':[],'limits':['Synthetic SQLite/Zstd facade fixture uses original reader; no installed corpus claim.','Actual original-iOS-binary paired-corpus test is disabled on this macOS gate; no engine/runtime credit for skip.','No full App, Simulator, signing, model or device gate.']}
active.write_text('PRO02 sole focused corpus native gate; jobs1\n')
code=1;started=time.monotonic()
try:
 with log.open('wb') as stream:r=subprocess.run(command,env=env,stdout=stream,stderr=subprocess.STDOUT)
 code=r.returncode
 record['phases'].append({'phase':'reader-and-absence','exit':code,'seconds':time.monotonic()-started,'log':str(log),'log_sha256':hashlib.sha256(log.read_bytes()).hexdigest()})
finally:
 after=snapshot();record.update({'completed':datetime.datetime.now(datetime.timezone.utc).isoformat(),'tracked_inputs_unchanged':before==after,'changed_inputs':[p for p in set(before)|set(after) if before.get(p)!=after.get(p)],'exit':code})
 active.unlink(missing_ok=True)
 record['status_after']=subprocess.check_output(g+['status','--porcelain'],text=True)
 resolved=workspace/'Package.resolved'
 if resolved.exists():
  record['resolved_sha256']=hashlib.sha256(resolved.read_bytes()).hexdigest()
  record['resolved_pins']=json.loads(resolved.read_text()).get('pins',[])
 (root/(prefix+'-result.json')).write_text(json.dumps(record,indent=2)+'\n')
 lock.close();print(json.dumps(record),flush=True)
raise SystemExit(code if before==after else 96)
