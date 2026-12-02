import pathlib,subprocess,json,hashlib,datetime,time,os,fcntl,shutil,traceback,signal,xml.etree.ElementTree as ET
root=pathlib.Path('/Users/m1/builds/pro02-torah-20261202');repo=root/'MaktabahSefariaExact';scratch=root/'.build-maktabah-sefaria-exact';prefix='maktabah-sefaria-native-r2'
source_path=root/(prefix+'-source.json');source=json.loads(source_path.read_text())
cases=['exactSegmentUsesOnlyTheVerifiedNamedEdition','strictReadRejectsUnprovenReferenceOrEdition','sectionFollowsActualAddressesAndRetainsVersionHoles','incompleteSectionIsRefusedWithoutPartialPublication','searchUsesMetadataOnlyAndAdvancesByRawRows','exactPagePreservesOriginalBooleanContinuation','partialServiceResponseCannotBecomeExactHits','originalCancellationStopsHeldTransportAndPublishesNothing','originalTransientInvalidationRefusesLateMetadata','postReceiptCapsAndRequestCapsRefuseResults']
record={'source':source['source'],'tree':source['tree'],'expected_methods':cases,'expected_invocations':25,'scope':'10 NEW constructed original Sefaria engine methods/25 invocations through13 actual production source symlinks. Original HTTPClient/RemoteStore/DTO/formatter/navigation/library models; no alternate engine. No live API, real corpus, UI/full App, auth, signing/device or performance qualification.','source_ledger_sha256':hashlib.sha256(source_path.read_bytes()).hexdigest(),'phases':[]}
def utc():return datetime.datetime.now(datetime.timezone.utc).isoformat()
def sha(b):return hashlib.sha256(b).hexdigest()
def git(*a):
 q=subprocess.run(['git','-C',str(repo),*a],capture_output=True,text=True,timeout=30);assert q.returncode==0,q.stdout+q.stderr;return q.stdout.strip()
def snapshot():
 out={f['path']:sha((repo/f['path']).read_bytes()) for f in source['physical_inputs']}
 for f in source['source_symlinks']:
  p=repo/f['path'];assert p.is_symlink() and str(p.resolve())==str(repo/f['resolved_path'])
  out[f['path']]=sha(os.readlink(p).encode())
 return out
def size():return int(subprocess.check_output(['du','-sk',str(scratch)],text=True).split()[0])*1024 if scratch.exists() else 0
def stop(p):
 if p.poll() is None:
  assert os.getpgid(p.pid)==p.pid;os.killpg(p.pid,signal.SIGTERM)
  try:return p.wait(timeout=15)
  except subprocess.TimeoutExpired:os.killpg(p.pid,signal.SIGKILL);return p.wait(timeout=15)
 return p.returncode
code=1;before=None;child=None;lock=None;owned=False;active=repo/'.storage-active'
record['started']=utc();(root/(prefix+'-driver.py')).write_bytes(pathlib.Path(__file__).read_bytes())
try:
 assert os.geteuid()!=0 and scratch.is_dir()
 assert json.loads((root/'maktabah-sefaria-native-r1-result.json').read_text())['runner_exit']==1
 record['retained_previous']='R1 compile failure612fc63b before tests; original production unchanged; add2 omitted original source symlinks, preserve actual intermediates.'
 assert record['source']=='665def4ff943240b97a1b3b2197f5f812dbb5476' and record['tree']=='732e987d1a059e8aa40e7a1fe8576fa3a0567fb1'
 assert record['source_ledger_sha256']=='5fa4a04a89c56f2c501d4d6224cf995fe6b8b540db466451c6dddf032e9df12a'
 assert git('rev-parse','HEAD')==record['source'] and git('rev-parse','HEAD^{tree}')==record['tree'] and not git('diff','--name-only','HEAD')
 before=snapshot();expected={f['path']:f['sha256'] for f in source['physical_inputs']+source['source_symlinks']};assert before==expected
 record.update({'physical_inputs':len(source['physical_inputs']),'source_links':len(source['source_symlinks'])})
 swift=subprocess.check_output(['xcrun','--find','swift'],text=True).strip()
 record['swift_version']=subprocess.check_output([swift,'--version'],text=True).strip();record['target_triple']='arm64-apple-macos26.0';record['language_mode']='Original Package.swift .v5'
 plan=json.loads(subprocess.check_output(['/Users/m1/.local/bin/mac-storage','plan','--workspace',str(repo),'--project','MaktabahOriginalSefariaExact','--profile','swiftpm-pro02'],text=True));record['plan']=plan
 lock=pathlib.Path('/Users/m1/.local/state/mac-storage/locks',plan['workspace_lock_key']).open('a');fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
 need=1024**3;margin=8*1024**3;free=shutil.disk_usage('/System/Volumes/Data').free;peer_allowance=0;peers=[]
 for row in subprocess.check_output(['ps','-axo','pid,ppid,etime,comm'],text=True).splitlines():
  if not any(x in row for x in ['xcodebuild','swift-frontend','swift-test','swift-build','xctest','clang','rustc','cargo']):continue
  pid=int(row.split()[0]);args=subprocess.run(['ps','-p',str(pid),'-o','args='],capture_output=True,text=True).stdout.strip()
  if not args:continue
  known=('lorvex-rich-native-20261129' in args and 'test-without-building' in args and '-only-testing:LorvexMobileUITests/' in args)
  allowance=(2 if known else 8)*1024**3;peer_allowance+=allowance;peers.append({'pid':pid,'command':args,'phase':'original single Lorvex runtime-only test' if known else 'unclassified native phase','allowance_bytes':allowance})
 record.update({'free_bytes_before':free,'incremental_estimate_bytes':need,'shared_os_margin_bytes':margin,'peer_allowance_bytes':peer_allowance,'peer_phases':peers,'memory_pressure':subprocess.check_output(['memory_pressure','-Q'],text=True).strip()})
 assert free>=need+margin+peer_allowance,'Actual phase capacity does not fit'
 with active.open('x') as f:f.write('PRO02 original Sefaria10 method gate '+utc()+'\n')
 owned=True;scratch.mkdir(exist_ok=True)
 xml=root/(prefix+'.xml');log=root/(prefix+'.log');assert not xml.exists() and not log.exists()
 command=[swift,'test','--package-path',source['package'],'--scratch-path',str(scratch),'--cache-path','/Users/m1/Library/Caches/org.swift.swiftpm','--jobs','1','--triple',record['target_triple'],'--filter','SefariaExactSourceTests','--xunit-output',str(xml)]
 record['command']=command;(root/(prefix+'-launch.json')).write_text(json.dumps(record,indent=2)+'\n')
 start=utc();clock=time.monotonic()
 with log.open('wb') as f:
  child=subprocess.Popen(command,stdout=f,stderr=subprocess.STDOUT,start_new_session=True)
  record['own_pid']=child.pid;record['own_pgid']=os.getpgid(child.pid);(root/(prefix+'-launch.json')).write_text(json.dumps(record,indent=2)+'\n')
  while True:
   try:code=child.wait(timeout=5);break
   except subprocess.TimeoutExpired:
    if shutil.disk_usage('/System/Volumes/Data').free<margin or size()>need or time.monotonic()-clock>1200:
     record['own_process_stopped_for_bound']=True;code=stop(child);break
 phase={'started':start,'seconds':time.monotonic()-clock,'native_exit':code,'log':str(log),'log_sha256':sha(log.read_bytes()),'xml_records':[]}
 record['phases'].append(phase)
 for p in [xml,xml.with_name(xml.stem+'-swift-testing.xml'),xml.with_name(xml.stem+'-xctest.xml')]:
  if p.exists():
   b=p.read_bytes();one={'path':str(p),'bytes':len(b),'sha256':sha(b)}
   try:one['cases']=[{'name':t.attrib.get('name'),'class':t.attrib.get('classname'),'time':t.attrib.get('time'),'failures':len(t.findall('failure'))+len(t.findall('error')),'skipped':len(t.findall('skipped'))} for t in ET.fromstring(b).iter('testcase')]
   except Exception as e:one['parse_error']=repr(e)
   phase['xml_records'].append(one)
 raw=log.read_text(errors='replace');phase['passed_method_lines']=[s for s in raw.splitlines() if 'Test ' in s and ' passed' in s];phase['suite_summaries']=[s for s in raw.splitlines() if 'Test run with' in s]
 record['test_binaries']=[]
 for bundle in scratch.rglob('*.xctest'):
  for f in ([bundle] if bundle.is_file() else list((bundle/'Contents/MacOS').glob('*'))):
   if f.is_file():record['test_binaries'].append({'path':str(f),'bytes':f.stat().st_size,'sha256':sha(f.read_bytes())})
 record['scratch_bytes_after']=size()
except BaseException as e:
 record['runner_error']=repr(e);record['traceback']=traceback.format_exc()
 if child is not None and child.poll() is None:stop(child)
 if code==0:code=97
finally:
 if before is not None:
  try:
   after=snapshot();record['inputs_unchanged']=before==after;record['changed_inputs']=[p for p in set(before)|set(after) if before.get(p)!=after.get(p)]
   record['head_after']=git('rev-parse','HEAD');record['tree_after']=git('rev-parse','HEAD^{tree}');record['tracked_diff']=git('diff','--name-only','HEAD')
   if before!=after or record['head_after']!=record['source'] or record['tree_after']!=record['tree'] or record['tracked_diff']:code=96
  except BaseException as e:record['input_error']=repr(e);code=96
 if owned:active.unlink(missing_ok=True)
 if lock:lock.close()
 record.update({'completed':utc(),'runner_exit':code,'coverage_qualification':'PENDING actual raw/XML method/parameter verification','free_bytes_after':shutil.disk_usage('/System/Volumes/Data').free,'own_marker_removed':not active.exists()})
 (root/(prefix+'-result.json')).write_text(json.dumps(record,indent=2)+'\n');print(json.dumps(record),flush=True)
raise SystemExit(code)
