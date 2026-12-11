import pathlib,subprocess,json,hashlib,datetime,time,os,fcntl,shutil,traceback,signal,re,xml.etree.ElementTree as ET
root=pathlib.Path('/Users/m1/builds/pro02-torah-20261202');repo=root/'AnytypeSefariaSearch';scratch=root/'.build-pinkha-source-18';prefix='pinkha-source-native-r3'
source_path=root/'pinkha-source-native-r2-source.json';source=json.loads(source_path.read_text())
expected='02c9fc7474bb720f95502daf85d458288dc16090';tree='46642e5a37967797a89ed35e9e0ff5a6eef99720'
cases=['searchPostReusesOriginalRetryPath','metadataOnlySearchDeduplicatesAndPagesOriginalOffsets','cursorsBindExactQueryLimitAndProvider','missingOrAmbiguousLanguageNeverSelectsFallback','inconsistentServiceIdentityIsRefused','exactEditionReadRejectsFallbackWarningsAndLanguageChange','exactEditionReadRejectsInconsistentReferenceMetadata','exactEditionReadUsesOriginalFormatterAndMetadata','cancelledMetadataStopsTheOriginalSearchRequest','searchReadAndCitationPreserveTheExistingEditionBytes','sourceContextNavigationUsesTheSameOriginalEditionWithoutFallback','failedSefariaPagePreservesOtherProviderHitsAndTheNetworkGate','generationChangesDoNotHideAnEditionButOtherSourcesRemainDistinct','selectedRelationshipRequiresARealResolvedAddressAndMatchingContext','exactAndLegacyNotesUseTheirOriginalBacklinksWithoutUpgradingLegacy','malformedOrFutureExactMetadataCannotFallBackToLegacy','originalCreationRetryRefusesCoarseEditionCollisionsAndPreservesMetadata','admittedUnlinkCannotBroadenOrEraseChangedRecordsOnRetry']
record={'source_sha':expected,'source_tree':tree,'scope':'18 NEW original PinkhaKit/SharedTorah methods, expected30 parameter invocations. Constructed original Sefaria HTTP client fixtures, same registry, pure original durable-note identity/admission helpers. No live Sefaria, UIKit/app service compilation, actual native note writer, whole App, SDK/auth, corpus/device qualification or prior cohort rerun.','expected_methods':cases,'expected_invocations':30,'source_ledger_sha256':hashlib.sha256(source_path.read_bytes()).hexdigest(),'phases':[]}
code=1;lock=None;owned=False;before=None;active=repo/'.storage-active';child=None;declared_locks={}
def utc():return datetime.datetime.now(datetime.timezone.utc).isoformat()
def sha(b):return hashlib.sha256(b).hexdigest()
def git(path,*args):
 q=subprocess.run(['git','-C',str(path),*args],capture_output=True,text=True,timeout=30)
 assert q.returncode==0,q.stdout+q.stderr
 return q.stdout.strip()
def size():return int(subprocess.check_output(['du','-sk',str(scratch)],text=True).split()[0])*1024 if scratch.exists() else 0
def snapshot():
 return {f["checkout"]+':'+f['path']:sha((pathlib.Path(source['checkouts'][f['checkout']]['path'])/f['path']).read_bytes()) for f in source['inputs']}
def stop(p):
 if p.poll() is None:
  assert os.getpgid(p.pid)==p.pid;os.killpg(p.pid,signal.SIGTERM)
  try:return p.wait(timeout=15)
  except subprocess.TimeoutExpired:os.killpg(p.pid,signal.SIGKILL);return p.wait(timeout=15)
 return p.returncode
record['started']=utc()
(root/(prefix+'-driver.py')).write_bytes(pathlib.Path(__file__).read_bytes())
try:
 assert os.geteuid()!=0
 assert source['source']==expected and source['tree']==tree and record['source_ledger_sha256']=='d4434dbea88403c6f0540851878bdf93d5f9e99fb9bfe92b6918cec03a362fce'
 assert scratch.is_dir() and json.loads((root/'pinkha-source-native-r1-result.json').read_text())['runner_exit']==1
 record['prior_attempt']='R1 compiler failure3f421ed9 before tests; R2 source-equal preparation refused existing scratch mkdir before Swift. Both retained. Reuse original compatible intermediates with exist_ok.'
 assert not json.loads((root/'pinkha-source-native-r2-result.json').read_text())['phases']
 for label,info in source['checkouts'].items():
  p=pathlib.Path(info['path'])
  assert git(p,'rev-parse','HEAD')==info['head'] and git(p,'rev-parse','HEAD^{tree}')==info['tree'] and not git(p,'diff','--name-only','HEAD'),label
 before=snapshot()
 assert before=={f['checkout']+':'+f['path']:f['sha256'] for f in source['inputs']}
 record['source_input_count']=len(before)
 for label,info in source['checkouts'].items():
  for rel in git(info['path'],'ls-files').splitlines():
   if pathlib.Path(rel).name=='Package.resolved':
    f=pathlib.Path(info['path'])/rel
    if f.is_file():declared_locks[(label,rel)]=f.read_bytes()
 record['declared_locks']=[]
 for (label,rel),data in declared_locks.items():
  dest=root/(prefix+'-declared-'+label+'-'+rel.replace('/','_'))
  dest.write_bytes(data);record['declared_locks'].append({'checkout':label,'path':rel,'bytes':len(data),'sha256':sha(data),'copy':str(dest)})
 swift=subprocess.check_output(['xcrun','--find','swift'],text=True).strip()
 record['swift_version']=subprocess.check_output([swift,'--version'],text=True).strip();record['target_triple']='arm64-apple-macos26.0'
 plan=json.loads(subprocess.check_output(['/Users/m1/.local/bin/mac-storage','plan','--workspace',str(repo),'--project','PinkhaExactSourceNotes','--profile','swiftpm-pro02'],text=True));record['plan']=plan
 lock=pathlib.Path('/Users/m1/.local/state/mac-storage/locks',plan['workspace_lock_key']).open('a');fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
 need=int(1.5*1024**3);margin=8*1024**3;base_size=size();free=shutil.disk_usage('/System/Volumes/Data').free
 rows=[s for s in subprocess.check_output(['ps','-axo','pid,ppid,etime,comm'],text=True).splitlines() if any(x in s for x in ['xcodebuild','swift-frontend','swift-test','swift-build','xctest','clang','rustc','cargo'])]
 peer_allowance=0;peers=[]
 for row in rows:
  pid=int(row.split()[0]);q=subprocess.run(['ps','-p',str(pid),'-o','args='],capture_output=True,text=True)
  args=q.stdout.strip()
  if not args:continue
  known=('lorvex-rich-native-20261129' in args and 'test-without-building' in args and '-only-testing:LorvexMobileUITests/' in args)
  allowance=(2 if known else 8)*1024**3
  peer_allowance+=allowance;peers.append({'pid':pid,'command':args,'phase':'original single Lorvex UI test-without-building' if known else 'unclassified native phase','allowance_bytes':allowance})
 record.update({'free_bytes_before':free,'incremental_estimate_bytes':need,'shared_os_margin_bytes':margin,'peer_allowance_bytes':peer_allowance,'peer_phases':peers,'scratch_bytes_before':base_size,'memory_pressure':subprocess.check_output(['memory_pressure','-Q'],text=True).strip(),'admission_reason':'Original package scratch previously below1.3GiB; 1.5GiB own ceiling,2GiB per known runtime-only Lorvex phase and8GiB shared OS margin. Last free trend14.47→14.01GB over10min. No peer stopped or storage deleted.'})
 assert free>=need+margin+peer_allowance,'Current actual phase capacity does not fit'
 with active.open('x') as f:f.write('PRO02 original Pinkha18 method gate '+utc()+'\n')
 owned=True;scratch.mkdir(exist_ok=True)
 xml=root/(prefix+'.xml');log=root/(prefix+'.log')
 assert not xml.exists() and not log.exists()
 command=[swift,'test','--package-path',str(repo/'Modules/PinkhaKit'),'--scratch-path',str(scratch),'--cache-path','/Users/m1/Library/Caches/org.swift.swiftpm','--jobs','1','--triple',record['target_triple'],'-Xswiftc','-strict-concurrency=complete','--filter','SefariaSearchProviderTests|SefariaSharedSearchRegistrationTests|TorahNoteSourceIdentityTests','--xunit-output',str(xml)]
 env=dict(os.environ,**source['environment']);record['command']=command;record['environment']=source['environment']
 (root/(prefix+'-launch.json')).write_text(json.dumps(record,indent=2)+'\n')
 started=utc();clock=time.monotonic()
 with log.open('wb') as f:
  child=subprocess.Popen(command,stdout=f,stderr=subprocess.STDOUT,env=env,start_new_session=True)
  record['own_pid']=child.pid;record['own_pgid']=os.getpgid(child.pid)
  (root/(prefix+'-launch.json')).write_text(json.dumps(record,indent=2)+'\n')
  while True:
   try:code=child.wait(timeout=5);break
   except subprocess.TimeoutExpired:
    if shutil.disk_usage('/System/Volumes/Data').free<margin or size()-base_size>need or time.monotonic()-clock>1200:
     record['own_process_stopped_for_bound']=True;code=stop(child);break
 phase={'phase':'new-original-pinkha-source-notes18','started':started,'seconds':time.monotonic()-clock,'native_exit':code,'log':str(log),'log_sha256':sha(log.read_bytes())}
 record['phases'].append(phase);phase['xml_records']=[]
 for p in [xml,xml.with_name(xml.stem+'-swift-testing.xml'),xml.with_name(xml.stem+'-xctest.xml')]:
  if p.exists():
   b=p.read_bytes();one={'path':str(p),'bytes':len(b),'sha256':sha(b)}
   try:one['cases']=[{'name':t.attrib.get('name'),'class':t.attrib.get('classname'),'time':t.attrib.get('time'),'failures':len(t.findall('failure'))+len(t.findall('error')),'skipped':len(t.findall('skipped'))} for t in ET.fromstring(b).iter('testcase')]
   except Exception as e:one['parse_error']=repr(e)
   phase['xml_records'].append(one)
 raw=log.read_text(errors='replace')
 phase['passed_method_lines']=[line for line in raw.splitlines() if 'Test ' in line and ' passed' in line]
 phase['suite_summaries']=[line for line in raw.splitlines() if 'Test run with' in line]
 record['scratch_bytes_after']=size()
 record['test_binaries']=[]
 for bundle in scratch.rglob('*.xctest'):
  candidates=[bundle] if bundle.is_file() else list((bundle/'Contents/MacOS').glob('*'))
  for f in candidates:
   if f.is_file():record['test_binaries'].append({'path':str(f),'bytes':f.stat().st_size,'sha256':sha(f.read_bytes())})
except BaseException as e:
 record['runner_error']=repr(e);record['traceback']=traceback.format_exc()
 if child is not None and child.poll() is None:stop(child)
 if code==0:code=97
finally:
 if before is not None:
  try:
   after=snapshot();record['changed_inputs_before_lock_restore']=[p for p in set(before)|set(after) if before.get(p)!=after.get(p)]
   record['actual_solver_locks']=[]
   for p in (repo/'Modules/PinkhaKit').rglob('Package.resolved'):
    b=p.read_bytes();dest=root/(prefix+'-actual-'+str(p.relative_to(repo)).replace('/','_'));dest.write_bytes(b)
    one={'path':str(p),'bytes':len(b),'sha256':sha(b),'copy':str(dest)}
    try:one['pins']=json.loads(b)
    except Exception as e:one['parse_error']=repr(e)
    record['actual_solver_locks'].append(one)
   record['declared_lock_restorations']=[]
   for (label,rel),data in declared_locks.items():
    p=pathlib.Path(source['checkouts'][label]['path'])/rel
    if p.read_bytes()!=data:
     actual=p.read_bytes();dest=root/(prefix+'-solver-before-restore-'+label+'-'+rel.replace('/','_'));dest.write_bytes(actual)
     record['declared_lock_restorations'].append({'checkout':label,'path':rel,'actual_sha256':sha(actual),'actual_copy':str(dest),'restored_declared_sha256':sha(data)});p.write_bytes(data)
   final=snapshot();record['source_inputs_unchanged_after_original_lock_restore']=final==before
   record['checkouts_after']={label:{'head':git(info['path'],'rev-parse','HEAD'),'tree':git(info['path'],'rev-parse','HEAD^{tree}'),'tracked_diff':git(info['path'],'diff','--name-only','HEAD')} for label,info in source['checkouts'].items()}
   if final!=before or any(v['head']!=source['checkouts'][k]['head'] or v['tree']!=source['checkouts'][k]['tree'] or v['tracked_diff'] for k,v in record['checkouts_after'].items()):code=96
  except BaseException as e:record['snapshot_error']=repr(e);code=96
 if owned:active.unlink(missing_ok=True)
 if lock:lock.close()
 record.update({'completed':utc(),'runner_exit':code,'coverage_qualification':'PENDING independent actual raw/XML method+parameter verification; native exit alone is not PASS','free_bytes_after':shutil.disk_usage('/System/Volumes/Data').free,'own_marker_removed':not active.exists()})
 (root/(prefix+'-result.json')).write_text(json.dumps(record,indent=2)+'\n');print(json.dumps(record),flush=True)
raise SystemExit(code)
