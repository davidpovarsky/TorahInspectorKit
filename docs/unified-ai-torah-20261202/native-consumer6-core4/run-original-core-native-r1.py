import pathlib,subprocess,json,hashlib,datetime,time,os,fcntl,shutil,re,traceback,tarfile,io,signal
root=pathlib.Path("/Users/m1/builds/pro02-torah-20261202");repo=root/"MaktabahActions";workspace=repo/"Source/Otzaria/Actions";scratch=root/".build-maktabah-actions";prefix="original-core-native-r1"
expected="bbe843cb024a63a52e17bc23b2107bd9c373bcf3"
methods=["testNativeContributionUsesOriginalWorkPolicyAndActionBudget","testNativeContributionCannotLeakToNestedRequestOrOrdinaryReplay","testNativeContributionRejectsForeignReferencesAndOversizePayload","testNativeWorkerHandoffWaitsAfterCancellationReturned"]
record={"source_sha":expected,"source_tree":"769e25749a417f1939ed03a952382dd316982bfa","core_tree":"65c2ba136a1d3ee9f436b028231762f7601287ec","expected_methods":methods,"started":datetime.datetime.now(datetime.timezone.utc).isoformat(),"scope":"Four NEW actual original ActionCore native-contribution methods only. Full original dependency-free package and tests compiled; only selected methods run. No app SDK, installed corpus, UI or device qualification.","phases":[]}
code=1;lock=None;active=workspace/".storage-active";owned=False;before=None
def utc():return datetime.datetime.now(datetime.timezone.utc).isoformat()
def sha(b):return hashlib.sha256(b).hexdigest()
def g(*a):
 r=subprocess.run(["git","-C",str(repo),*a],capture_output=True,text=True,timeout=30);assert r.returncode==0,r.stderr;return r.stdout.strip()
def processes():return [s[:500] for s in subprocess.check_output(["ps","-axo","pid,ppid,etime,comm"],text=True).splitlines() if any(x in s for x in ["xcodebuild","swift-frontend","swift-test","swift-build","clang","rustc","cargo"])]
def inventory():
 files=[workspace/"Package.swift"]+[p for sub in ["Sources","Tests"] for p in (workspace/sub).rglob("*") if p.is_file() or p.is_symlink()]
 return {str(p.relative_to(repo)):sha(p.read_bytes()) for p in files}
def size():return int(subprocess.check_output(["du","-sk",str(scratch)],text=True).split()[0])*1024 if scratch.exists() else 0
def stop(process):
 if process.poll() is None:
  assert os.getpgid(process.pid)==process.pid
  os.killpg(process.pid,signal.SIGTERM)
  try:return process.wait(timeout=20)
  except subprocess.TimeoutExpired:os.killpg(process.pid,signal.SIGKILL);return process.wait(timeout=20)
 return process.returncode
try:
 assert g("rev-parse","HEAD")==expected and g("rev-parse","HEAD^{tree}")==record["source_tree"]
 assert g("rev-parse","HEAD:Source/Otzaria/Actions")==record["core_tree"]
 assert not g("diff","--name-only","HEAD")
 raw=subprocess.check_output(["git","-C",str(repo),"archive",expected,"Source/Otzaria/Actions/Package.swift","Source/Otzaria/Actions/Sources","Source/Otzaria/Actions/Tests"])
 desired={}
 with tarfile.open(fileobj=io.BytesIO(raw)) as t:
  for m in t.getmembers():
   if m.isdir():continue
   assert m.isfile();desired[m.name]=sha(t.extractfile(m).read())
 before=inventory();assert len(before)==63 and before==desired
 record["source_inputs"]=len(before);(root/(prefix+"-input.json")).write_text(json.dumps(before,indent=2)+"\n")
 plan=json.loads(subprocess.check_output(["mac-storage","plan","--workspace",str(workspace),"--project","OtzariaActionCore","--profile","swiftpm-pro02"],text=True));record["plan"]=plan
 lock=pathlib.Path("/Users/m1/.local/state/mac-storage/locks",plan["workspace_lock_key"]).open("a");fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
 need=1024**3;margin=2*1024**3;base_size=size();free=shutil.disk_usage(root).free
 record.update({"free_bytes":free,"incremental_estimate_bytes":need,"margin_bytes":margin,"scratch_bytes_before":base_size,"other_native_processes":processes(),"memory_pressure":subprocess.check_output(["memory_pressure"],text=True)[-1600:]})
 assert free>=need+margin and not record["other_native_processes"],"Resource or native-owner admission failed"
 with active.open("x") as f:f.write("PRO02 original ActionCore4; "+utc()+"\n")
 owned=True
 record["swift_version"]=subprocess.check_output(["swift","--version"],text=True).strip()
 command=["swift","test","--package-path",str(workspace),"--scratch-path",str(scratch),"--cache-path","/Users/m1/Library/Caches/org.swift.swiftpm","--jobs","1","-Xswiftc","-strict-concurrency=complete","--filter","ReadSectionActionTests/testNative"]
 record["command"]=command;(root/(prefix+"-launch.json")).write_text(json.dumps(record,indent=2)+"\n")
 log=root/(prefix+"-tests.log");start=time.monotonic();started=utc()
 with log.open("wb") as f:
  process=subprocess.Popen(command,stdout=f,stderr=subprocess.STDOUT,start_new_session=True)
  while True:
   try:code=process.wait(timeout=5);break
   except subprocess.TimeoutExpired:
    if shutil.disk_usage(root).free<margin or size()-base_size>need or time.monotonic()-start>900:
     record["own_process_stopped_for_bound"]=True;code=stop(process);break
 lines=log.read_text(errors="replace").splitlines()
 actual=sorted(set(name for line in lines if "passed" in line and ("Test Case" in line or "✔ Test" in line) for name in re.findall(r"\b(testNative\w+)\b",line)))
 record["phases"].append({"phase":"new-original-core4","command":command,"started":started,"seconds":time.monotonic()-start,"exit":code,"log":str(log),"log_sha256":sha(log.read_bytes()),"actual_passed":actual})
 if code==0:assert actual==sorted(methods),"Actual selected four-method pass list differs"
 record["scratch_bytes_after"]=size()
except BaseException as error:
 record["runner_error"]=repr(error);record["traceback"]=traceback.format_exc()
 if code==0:code=97
finally:
 if before is not None:
  try:
   after=inventory();record["source_inputs_unchanged"]=before==after;record["changed_inputs"]=[p for p in set(before)|set(after) if before.get(p)!=after.get(p)]
   if before!=after:code=96
  except BaseException as error:record["snapshot_error"]=repr(error);code=96
 if owned:active.unlink(missing_ok=True)
 if lock:lock.close()
 record.update({"completed":utc(),"exit":code,"free_bytes_after":shutil.disk_usage(root).free,"own_marker_removed":not active.exists()})
 (root/(prefix+"-result.json")).write_text(json.dumps(record,indent=2)+"\n");print(json.dumps(record),flush=True)
raise SystemExit(code)
