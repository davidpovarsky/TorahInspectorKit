import pathlib,subprocess,json,hashlib,datetime,time,os,fcntl,shutil,re,traceback,signal
root=pathlib.Path("/Users/m1/builds/pro02-torah-20261202")
repo=root/"Anytype";workspace=repo/"Modules/PinkhaKit";scratch=root/".build-notebook";prefix="pinkha-shared-native-r3"
expected="aaade3aa0c28d722c91f4bd89739448de610c204"
record={"source_sha":expected,"source_tree":"6944003f5e71a5e2cf0b592bef2629e553133366","started":datetime.datetime.now(datetime.timezone.utc).isoformat(),"phases":[],"scope":"Three NEW original provider-picker methods only. Prior provider3 actually passed at d47 in R2 and is not rerun. Original Kit968 and Maktabah ea148; constructed transports/lifetimes, not real network, installed corpus, native editor mutation or whole App acceptance."}
record["prior_attempt"]={"path":str(root/"pinkha-shared-native-r1-result.json"),"sha256":hashlib.sha256((root/"pinkha-shared-native-r1-result.json").read_bytes()).hexdigest(),"result":"Zero tests; Swift6.4 ambiguity in original existing bridge fixture; four explicit PinkhaKit type/initializer qualifications, production and assertions unchanged."}
record["prior_provider_phase"]={"path":str(root/"pinkha-shared-native-r2-result.json"),"sha256":hashlib.sha256((root/"pinkha-shared-native-r2-result.json").read_bytes()).hexdigest(),"closed":"Three actual SharedSourceCompositionTests passed; picker3 compiled zero tests due missing required original note-service fixture."}
code=1;locks=[];active=repo/".storage-active";owned=False;before=None;original_presentation_lock=None
def utc():return datetime.datetime.now(datetime.timezone.utc).isoformat()
def sha(b):return hashlib.sha256(b).hexdigest()
def git(at,*a):
 r=subprocess.run(["git","-C",str(at),*a],capture_output=True,text=True,timeout=40);assert r.returncode==0,r.stderr;return r.stdout.strip()
def processes():
 return [s[:500] for s in subprocess.check_output(["ps","-axo","pid,ppid,etime,comm"],text=True).splitlines() if any(x in s for x in ["xcodebuild","swift-frontend","swift-test","swift-build","clang","rustc","cargo"])]
def snapshot(names):return {name:sha((root/name).read_bytes()) for name in names}
def stop_own(process):
 if process.poll() is None:
  assert os.getpgid(process.pid)==process.pid
  os.killpg(process.pid,signal.SIGTERM)
  try:return process.wait(timeout=20)
  except subprocess.TimeoutExpired:
   os.killpg(process.pid,signal.SIGKILL);return process.wait(timeout=20)
 return process.returncode
try:
 assert git(repo,"rev-parse","HEAD")==expected
 assert git(repo,"rev-parse","HEAD^{tree}")==record["source_tree"]
 assert not git(repo,"diff","--name-only","HEAD")
 assert git(root/"Maktabah","rev-parse","HEAD")=="ea148d6551f5068b51070f07a0281affd05fdb92"
 assert not git(root/"Maktabah","diff","--name-only","HEAD")
 kit_manifest=json.loads((root/"kit-native-r1-input.json").read_text())
 assert len(kit_manifest)==44
 for name,digest in kit_manifest.items():assert sha((root/"TorahInspectorKit"/name).read_bytes())==digest,name
 names=["TorahInspectorKit/"+name for name in kit_manifest]
 for at,prefix_name,paths in [(repo,"Anytype",["Modules/PinkhaKit","Modules/PinkhaTorahPresentation","Modules/Loc"]),(root/"Maktabah","Maktabah",[])]:
  tracked=git(at,"ls-files",*paths).splitlines()
  names += [prefix_name+"/"+p for p in tracked if (at/p).is_file() and not p.endswith("Package.resolved")]
 before=snapshot(names);record["source_inputs"]=len(before)
 (root/(prefix+"-input.json")).write_text(json.dumps(before,indent=2)+"\n")
 suites=[("provider-picker3",repo/"Modules/PinkhaTorahPresentation","SharedProviderSelectionTests",["explicitLocalProviderPreservesItsOpaqueAddressAndPayload","providerSwitchRetiresAnAlreadySuspendedSearch","oldProviderResultCannotResolveOrApplyAfterProviderSwitch"])]
 record["expected_methods"]=[n for _,_,_,ns in suites for n in ns]
 plan=json.loads(subprocess.check_output(["mac-storage","plan","--workspace",str(repo),"--project","PinkhaSharedTorah","--profile","swiftpm-pro02"],text=True));record["plan"]=plan
 # The prior Notebook scratch has its own original workspace lock too; no other
 # P2 worker may use that retained cache while these two original packages run.
 prior=json.loads((root/"notebook-native-r2-result.json").read_text())["plan"]
 for key in sorted({plan["workspace_lock_key"],prior["workspace_lock_key"]}):
  lock=pathlib.Path("/Users/m1/.local/state/mac-storage/locks",key).open("a");fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB);locks.append(lock)
 need=1536*1024**2;margin=2*1024**3
 start_free=shutil.disk_usage(root).free
 scratch_before=int(subprocess.check_output(["du","-sk",str(scratch)],text=True).split()[0])*1024
 record.update({"free_bytes":start_free,"incremental_estimate_bytes":need,"margin_bytes":margin,"scratch_bytes_before":scratch_before,"other_native_processes":processes(),"memory_pressure":subprocess.check_output(["memory_pressure"],text=True)[-1600:]})
 assert start_free>=need+margin,"bounded incremental package gate cannot fit"
 assert not record["other_native_processes"],"another native compiler/test owner is active"
 with active.open("x") as f:f.write("PRO02 sole new consumer6; jobs1; "+utc()+"\n")
 owned=True
 env=os.environ.copy();env.update({"GIT_TERMINAL_PROMPT":"0","TORAH_INSPECTOR_KIT_ROOT":str(root/"TorahInspectorKit"),"OTZARIA_SHARED_CORPUS_ROOT":str(root/"Maktabah")})
 env.pop("OTZARIA_ORIGINAL_ZAYIT_XCFRAMEWORK",None)
 record["environment"]={k:env[k] for k in ["TORAH_INSPECTOR_KIT_ROOT","OTZARIA_SHARED_CORPUS_ROOT"]}
 record["swift_version"]=subprocess.check_output(["swift","--version"],text=True).strip()
 presentation_lock=repo/"Modules/PinkhaTorahPresentation/Package.resolved"
 original_presentation_lock=presentation_lock.read_bytes()
 (root/(prefix+"-declared-presentation-Package.resolved")).write_bytes(original_presentation_lock)
 record["declared_presentation_lock_sha256"]=sha(original_presentation_lock)
 record["dependency_resolution_note"]="Use documented exact local original-source overrides. Original manifest pins Zstd exactly1.5.7. Preserve stale declared presentation lock separately; retain actually resolved local-source lock per phase and restore declared tracked bytes afterward. No new dependency version is admitted."
 for phase,package,suite,expected_methods in suites:
  assert not processes(),"another native compiler/test appeared before phase"
  command=["swift","test","--package-path",str(package),"--scratch-path",str(scratch),"--cache-path","/Users/m1/Library/Caches/org.swift.swiftpm","--jobs","1","--filter",suite]
  record["next_command"]=command
  (root/(prefix+"-launch.json")).write_text(json.dumps(record,indent=2)+"\n")
  log=root/(prefix+"-"+phase+".log");started=utc();clock=time.monotonic()
  with log.open("wb") as stream:
   process=subprocess.Popen(command,env=env,stdout=stream,stderr=subprocess.STDOUT,start_new_session=True)
   while True:
    try:code=process.wait(timeout=5);break
    except subprocess.TimeoutExpired:
     if shutil.disk_usage(root).free<margin or time.monotonic()-clock>900:
      record["own_process_stopped_for_bound"]=phase;code=stop_own(process);break
  raw=log.read_text(errors="replace")
  passed=re.findall(r"✔ Test (\w+)\(\) passed",raw)
  result={"phase":phase,"command":command,"started":started,"seconds":time.monotonic()-clock,"exit":code,"log":str(log),"log_sha256":sha(log.read_bytes()),"actual_passed":passed,"expected_methods":expected_methods}
  record["phases"].append(result)
  resolved=package/"Package.resolved"
  if resolved.exists():
   b=resolved.read_bytes();(root/(prefix+"-"+phase+"-Package.resolved")).write_bytes(b)
   pins=json.loads(b)["pins"];result["resolved_sha256"]=sha(b);result["pins"]=pins
   assert len(pins)==1 and pins[0]["identity"]=="zstd" and pins[0]["state"]["revision"]=="f8745da6ff1ad1e7bab384bd1f9d742439278e99" and pins[0]["state"]["version"]=="1.5.7","unexpected resolved dependency"
  if code!=0:break
  assert len(passed)==3 and set(passed)==set(expected_methods),"actual three-method pass list differs"
 record["scratch_bytes_after"]=int(subprocess.check_output(["du","-sk",str(scratch)],text=True).split()[0])*1024
 assert record["scratch_bytes_after"]-scratch_before<=need,"actual cache growth exceeded declared increment"
except BaseException as error:
 record["runner_error"]=repr(error);record["traceback"]=traceback.format_exc()
 if code==0:code=97
finally:
 if original_presentation_lock is not None:
  p=repo/"Modules/PinkhaTorahPresentation/Package.resolved"
  if p.exists():
   (root/(prefix+"-final-local-Package.resolved")).write_bytes(p.read_bytes())
  p.write_bytes(original_presentation_lock)
  record["tracked_declared_lock_restored"]=sha(p.read_bytes())==sha(original_presentation_lock)
 if before is not None:
  try:
   after=snapshot(before);record["source_inputs_unchanged"]=after==before;record["changed_inputs"]=[p for p in set(before)|set(after) if before.get(p)!=after.get(p)]
   if before!=after:code=96
  except BaseException as error:record["snapshot_error"]=repr(error);code=96
 if owned:active.unlink(missing_ok=True)
 for lock in locks:lock.close()
 record.update({"completed":utc(),"exit":code,"free_bytes_after":shutil.disk_usage(root).free,"own_marker_removed":not active.exists()})
 (root/(prefix+"-result.json")).write_text(json.dumps(record,indent=2)+"\n")
 print(json.dumps(record),flush=True)
raise SystemExit(code)
