import pathlib,subprocess,json,hashlib,time,sys,shutil,os,signal,re,fcntl
root=pathlib.Path('/Users/m1/builds/TorahInspectorKit-completion-reader-section-identity-20261204')
source=root/'source'
lease=(root/'native.lock').open('w')
fcntl.flock(lease.fileno(),fcntl.LOCK_EX|fcntl.LOCK_NB)
phase='section-previous-baseline-r2'
expected=json.loads((root/'both-directions-baseline-source-manifest.json').read_text())
def inventory():
 return {str(p.relative_to(source)):hashlib.sha256(p.read_bytes()).hexdigest() for p in source.rglob('*') if p.is_file()}
before=inventory()
assert before==expected,'source changed before original adjacent-section baseline'
cmd=['/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swift','test','--package-path',str(source),'--scratch-path','/Users/m1/builds/TorahInspectorKit-completion-note-view-lifetime-20261204/.build','--jobs','2','--filter','BoundReaderIdentityHostTests/originalMountedReaderPrependsDistinctBoundAdjacentSections']
log=root/(phase+'.log')
started=time.time()
with log.open('w') as output:
 output.write('Exact original full Package.swift graph; native new previous-section method only; no accepted method replay.\n');output.flush()
 child=subprocess.Popen(cmd,stdout=output,stderr=subprocess.STDOUT,start_new_session=True)
 try:
  code=child.wait(timeout=180)
 except subprocess.TimeoutExpired:
  os.killpg(child.pid,signal.SIGTERM)
  try: code=child.wait(timeout=10)
  except subprocess.TimeoutExpired:
   os.killpg(child.pid,signal.SIGKILL);code=child.wait(timeout=10)
after=inventory()
raw=log.read_text()
clean=re.sub(r'\x1b\[[0-9;]*m','',raw)
summary_present='Test run with 1 test in 1 suite passed' in clean
validation_code=code if code else (0 if summary_present and before==after else 88)
toolchain={'xcode':subprocess.check_output(['/usr/bin/xcodebuild','-version'],text=True).strip(),'swift':subprocess.check_output(['/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/swift','--version'],text=True).strip(),'macos':subprocess.check_output(['/usr/bin/sw_vers','-productVersion'],text=True).strip()}
result={'phase':phase,'base':'ea2fd77e714ee6f2e27987c00d466a3fc58977b9','command':cmd,'host':'b9c3396a-d75c-4700-870e-9cb7387c97ae','started_at':started,'ended_at':time.time(),'swift_returncode':code,'child_pid':child.pid,'source_files':len(before),'validation_returncode':validation_code,'required_summary_present':summary_present,'expected_methods':1,'expected_case_invocations':3,'toolchain':toolchain,'source_unchanged':before==after,'changed_sources':[p for p in set(before)|set(after) if before.get(p)!=after.get(p)],'test_sha256':before['Tests/TorahInspectorUITests/BoundReaderIdentityHostTests.swift'],'production_sha256':{p:before[p] for p in ['Sources/TorahInspectorUI/TorahSourceReaderView.swift']},'log_sha256':hashlib.sha256(log.read_bytes()).hexdigest(),'free_bytes':shutil.disk_usage('/System/Volumes/Data').free}
(root/(phase+'-result.json')).write_text(json.dumps(result,indent=2,sort_keys=True))
print(json.dumps(result))
print('\n'.join(line[:350] for line in log.read_text().splitlines()[-45:]))
sys.exit(validation_code if before==after else 90)
