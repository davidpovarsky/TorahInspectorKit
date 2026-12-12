import pathlib,subprocess,json,hashlib,datetime,time,os,fcntl,shutil,traceback,signal,re,xml.etree.ElementTree as ET
root=pathlib.Path("/Users/m1/builds/pro02-torah-20261202");repo=root/"TorahCorpusKit";scratch=root/".build-kit-unified-search";prefix="kit-search-native-r1"
source=json.loads((root/"kit-search-source-r1.json").read_text())
expected="3fb9b701af7a31f6d04dc914b127ac92ac15ecfb";tree="c4706f138f145c32aecdfc43f6bf37b24bcee52d"
cases=["searchSelectionAndActualTransferKeepEditionBytesAndLegacyDecode","strictRepositoryRefusesUnversionedCacheAndMissingBridge","adjacentOriginalReferenceKeepsResolvedEditionAndGeneration","missingNotesCapabilityIsNotAnEmptyOriginalNotesResult","allAndCorpusScopesUseRegistryAndPreserveOfflinePartialFailure","continuedPageUsesOnlyOriginalNonexhaustedCursor","cancelledHeldSearchCannotReplaceCurrentResultsOrOpenAfterRetirement","originalValidatorWithdrawalBlocksPublicationAndLibraryAction","statusAndReaderRestorationRequireRealGenerationWitnesses"]
record={"source_sha":expected,"source_tree":tree,"scope":"Nine NEW original Core/UI component methods for exact source identity, strict reads/cache/adjacent context, missing notes, original registry search, cursor/partial failure, lifetime and truthful corpus status. Production registry/repository/presentation state with constructed callbacks; no live API, native corpus engine, App UI/device or prior closed cohort execution.","expected_cases":cases,"phases":[]}
code=1;lock=None;owned=False;before=None;active=repo/".storage-active";p=None
def utc():return datetime.datetime.now(datetime.timezone.utc).isoformat()
def sha(b):return hashlib.sha256(b).hexdigest()
def g(*args):
 q=subprocess.run(["git","-C",str(repo),*args],capture_output=True,text=True,timeout=30);assert q.returncode==0,q.stdout+q.stderr;return q.stdout.strip()
def size():return int(subprocess.check_output(["du","-sk",str(scratch)],text=True).split()[0])*1024 if scratch.exists() else 0
def snapshot():return {f["path"]:sha((repo/f["path"]).read_bytes()) for f in source["inputs"]}
def processes():return [s for s in subprocess.check_output(["ps","-axo","pid,ppid,etime,comm"],text=True).splitlines() if any(x in s for x in ["xcodebuild","swift-frontend","swift-test","swift-build","xctest","clang","rustc","cargo"])]
def stop(child):
 if child.poll() is None:
  assert os.getpgid(child.pid)==child.pid;os.killpg(child.pid,signal.SIGTERM)
  try:return child.wait(timeout=15)
  except subprocess.TimeoutExpired:os.killpg(child.pid,signal.SIGKILL);return child.wait(timeout=15)
 return child.returncode
record["started"]=utc()
try:
 assert os.geteuid()!=0
 assert source["source"]==expected and source["tree"]==tree
 assert g("rev-parse","HEAD")==expected and g("rev-parse","HEAD^{tree}")==tree and not g("diff","--name-only","HEAD")
 before=snapshot();assert before=={f["path"]:f["sha256"] for f in source["inputs"]}
 for f in source["inputs"]:assert (repo/f["path"]).stat().st_size==f["bytes"]
 record["source_input_count"]=len(before)
 (root/(prefix+"-inputs.json")).write_text(json.dumps(source,indent=2)+"\n")
 swift=subprocess.check_output(["xcrun","--find","swift"],text=True).strip()
 help_text=subprocess.check_output([swift,"test","--help"],text=True)
 assert "--triple" in help_text and "--xunit-output" in help_text
 record["swift_version"]=subprocess.check_output([swift,"--version"],text=True).strip()
 record["target_triple"]="arm64-apple-macos26.0"
 plan=json.loads(subprocess.check_output(["mac-storage","plan","--workspace",str(repo),"--project","TorahInspectorKitUnifiedSearch","--profile","swiftpm-pro02"],text=True));record["plan"]=plan
 lock=pathlib.Path("/Users/m1/.local/state/mac-storage/locks",plan["workspace_lock_key"]).open("a");fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
 need=1024**3;margin=10*1024**3;base_size=size();free=shutil.disk_usage(root).free;peers=processes()
 # Any currently visible unclassified native phase receives a conservative 8GiB
 # allowance. A failed fit is preflight only; no peer process is stopped.
 peer_allowance=0
 peer_phases=[]
 for row in peers:
  pid=int(row.split()[0])
  args=subprocess.check_output(["ps","-p",str(pid),"-o","args="],text=True).strip()
  is_original_lorvex_runtime=("lorvex-rich-native-20261129" in args and "test-without-building" in args and any(case in args for case in ["-only-testing:LorvexMobileUITests/TaskMatrixIntegrationTests/testMatrixCanonicalEditsAndCancellationSurviveRelaunch","-only-testing:LorvexMobileUITests/TaskWorkspaceIntegrationTests/testVisualTaskCompletionSurvivesRelaunch"]))
  peer_phases.append({"pid":pid,"observed_command":args,"phase":"original Lorvex single UI test-without-building" if is_original_lorvex_runtime else "unclassified native phase"})
  peer_allowance+=2*1024**3 if is_original_lorvex_runtime else 8*1024**3
 record["peer_phase_admission"]=peer_phases
 record["phase_admission_reason"]="The original overlapping Lorvex single test-without-building, if still live, receives 2GiB runtime result growth allowance. Retain 10GiB shared margin and 1GiB own bound; unrelated unclassified native phases require separate admission."
 record.update({"free_bytes":free,"incremental_estimate_bytes":need,"shared_margin_bytes":margin,"current_peer_allowance_bytes":peer_allowance,"scratch_bytes_before":base_size,"other_native_processes":peers,"memory_pressure":subprocess.check_output(["memory_pressure"],text=True)[-1300:]})
 assert free>=need+margin+peer_allowance,"Current phase capacity does not fit; inspect peer phase before any retry"
 with active.open("x") as f:f.write("PRO02 sole new Kit exact-source4 unified-search5; "+utc()+"\n")
 owned=True;scratch.mkdir(exist_ok=True)
 xml=root/(prefix+".xml");log=root/(prefix+".log")
 command=[swift,"test","--package-path",str(repo),"--scratch-path",str(scratch),"--cache-path","/Users/m1/Library/Caches/org.swift.swiftpm","--jobs","1","--triple",record["target_triple"],"-Xswiftc","-strict-concurrency=complete","--filter","TorahInspectorExactSourceTests|TorahInspectorUnifiedSearchTests","--xunit-output",str(xml)]
 record["command"]=command
 (root/(prefix+"-launch.json")).write_text(json.dumps(record,indent=2)+"\n")
 start=utc();clock=time.monotonic()
 with log.open("wb") as f:
  p=subprocess.Popen(command,stdout=f,stderr=subprocess.STDOUT,start_new_session=True)
  record["own_pid"]=p.pid;record["own_pgid"]=os.getpgid(p.pid)
  (root/(prefix+"-launch.json")).write_text(json.dumps(record,indent=2)+"\n")
  while True:
   try:code=p.wait(timeout=5);break
   except subprocess.TimeoutExpired:
    if shutil.disk_usage(root).free<margin or size()-base_size>need or time.monotonic()-clock>1200:
     record["own_process_stopped_for_bound"]=True;code=stop(p);break
 phase={"phase":"nine-new-original-kit-search-source-methods","started":start,"seconds":time.monotonic()-clock,"exit":code,"log":str(log),"log_sha256":sha(log.read_bytes())}
 record["phases"].append(phase)
 actual_xml=[q for q in [xml,xml.with_name(xml.stem+"-swift-testing.xml"),xml.with_name(xml.stem+"-xctest.xml")] if q.exists()]
 phase["xml_records"]=[]
 for q in actual_xml:
  blob=q.read_bytes();tests=list(ET.fromstring(blob).iter("testcase"))
  phase["xml_records"].append({"path":str(q),"bytes":len(blob),"sha256":sha(blob),"cases":[{"name":t.attrib.get("name"),"class":t.attrib.get("classname"),"time":t.attrib.get("time"),"failures":len(t.findall("failure"))+len(t.findall("error")),"skipped":len(t.findall("skipped"))} for t in tests]})
 raw_log=log.read_text(errors="replace")
 phase["actual_passed"]=[name for name in cases if re.search(r"\bTest "+re.escape(name)+r"\(\) passed",raw_log)]
 phase["actual_suite_counts"]=[int(x) for x in re.findall(r"Test run with (\d+) tests?(?: in \d+ suites?)? passed",raw_log)]
 if code==0:
  assert sorted(phase["actual_passed"])==sorted(cases),"Actual named method receipts incomplete"
  assert phase["actual_suite_counts"]==[9],"Actual suite count is not the nine selected methods"
  actual_cases=[x for q in phase["xml_records"] for x in q["cases"]]
  assert len(actual_cases)==9 and sorted(x["name"].removesuffix("()") for x in actual_cases)==sorted(cases),"Nine original XML cases required"
  for q in phase["xml_records"]:
   assert all(x["failures"]==0 and x["skipped"]==0 for x in q["cases"])
 record["scratch_bytes_after"]=size()
except BaseException as error:
 record["runner_error"]=repr(error);record["traceback"]=traceback.format_exc()
 if p is not None and p.poll() is None:stop(p)
 if code==0:code=97
finally:
 if before is not None:
  try:
   after=snapshot();record["source_inputs_unchanged"]=before==after;record["changed_inputs"]=[p for p in set(before)|set(after) if before.get(p)!=after.get(p)]
   record["head_unchanged"]=g("rev-parse","HEAD")==expected;record["tracked_status"]=g("diff","--name-only","HEAD")
   if before!=after or not record["head_unchanged"] or record["tracked_status"]:code=96
  except BaseException as error:record["snapshot_error"]=repr(error);code=96
 if owned:active.unlink(missing_ok=True)
 if lock:lock.close()
 record.update({"completed":utc(),"exit":code,"free_bytes_after":shutil.disk_usage(root).free,"own_marker_removed":not active.exists()})
 (root/(prefix+"-result.json")).write_text(json.dumps(record,indent=2)+"\n")
 print(json.dumps(record),flush=True)
raise SystemExit(code)
