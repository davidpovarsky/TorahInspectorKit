import sys,pathlib,subprocess,json,datetime,hashlib,time,os,fcntl,shutil
name=sys.argv[1];root=pathlib.Path('/Users/m1/builds/pro02-torah-20261202');workspace=root/name
project='NotebookTorahIntegration' if name=='Notebook' else 'HanlinTorahTools'
plan_cmd=['mac-storage','plan','--workspace',str(workspace),'--project',project,'--profile','swiftpm-pro02']
p=subprocess.run(plan_cmd,text=True,capture_output=True,check=True);plan=json.loads(p.stdout)
lock=pathlib.Path('/Users/m1/.local/state/mac-storage/locks',plan['workspace_lock_key']).open('a');fcntl.flock(lock,fcntl.LOCK_EX|fcntl.LOCK_NB)
free=shutil.disk_usage(root).free
need=3*1024**3
if free<need+2*1024**3:raise RuntimeError('incremental_estimate_cannot_fit')
active=workspace/'.storage-active';active.write_text('PRO02 single-owner focused native check\n')
def snapshot():
 result={}
 for repo in ([workspace,root/'Anytype'] if name=='Notebook' else [workspace]):
  names=subprocess.check_output(['git','-C',str(repo),'ls-files','-z']).split(b'\0')
  for rel in names:
   if not rel:continue
   f=repo/os.fsdecode(rel)
   if f.is_file():result[str(f.relative_to(root))]=hashlib.sha256(f.read_bytes()).hexdigest()
 for f in (root/'TorahInspectorKit').rglob('*'):
  if f.is_file():result[str(f.relative_to(root))]=hashlib.sha256(f.read_bytes()).hexdigest()
 return result
before=snapshot();prefix=name.lower()+'-native-'+sys.argv[2];(root/(prefix+'-input.json')).write_text(json.dumps(before,indent=2)+'\n')
env=os.environ.copy();env.update({'GIT_TERMINAL_PROMPT':'0','TORAH_INSPECTOR_KIT_ROOT':str(root/'TorahInspectorKit'),'TORAH_INSPECTOR_KIT_PATH':str(root/'TorahInspectorKit'),'NOTEBOOK_UNIFIED_DOCUMENTS_ROOT':str(root/'Anytype')})
phases=[('integration',workspace/'Packages/NotebookTorahIntegration','NotebookTorahSessionTests'),('workspace',workspace/'Packages/NotebookKit','WorkspaceExtensionTests')] if name=='Notebook' else [('tools',workspace/'Packages/HanlinTorahTools','HanlinTorahToolsTests')]
record={'name':name,'source_sha':subprocess.check_output(['git','-C',str(workspace),'rev-parse','HEAD'],text=True).strip(),'source_tree':subprocess.check_output(['git','-C',str(workspace),'rev-parse','HEAD^{tree}'],text=True).strip(),'plan':plan,'free_bytes':free,'incremental_estimate_bytes':need,'margin_bytes':2*1024**3,'started':datetime.datetime.now(datetime.timezone.utc).isoformat(),'phases':[],'source_inputs':len(before)}
exitcode=1
try:
 for phase,package,filter0 in phases:
  command=['swift','test','--package-path',str(package),'--scratch-path',str(root/('.build-'+name.lower())),'--jobs','1','--filter',filter0]
  log=root/(prefix+'-'+phase+'.log');start=time.monotonic()
  with log.open('wb') as stream:r=subprocess.run(command,env=env,stdout=stream,stderr=subprocess.STDOUT)
  row={'phase':phase,'command':command,'exit':r.returncode,'seconds':time.monotonic()-start,'log':str(log),'log_sha256':hashlib.sha256(log.read_bytes()).hexdigest()};record['phases'].append(row);print(json.dumps(row),flush=True)
  (root/(prefix+'-result.json')).write_text(json.dumps(record,indent=2)+'\n')
  if r.returncode:break
 exitcode=r.returncode
finally:
 after=snapshot();record.update({'completed':datetime.datetime.now(datetime.timezone.utc).isoformat(),'tracked_inputs_unchanged':before==after,'changed_inputs':[p for p in set(before)|set(after) if before.get(p)!=after.get(p)],'exit':exitcode,'status_after':subprocess.check_output(['git','-C',str(workspace),'status','--porcelain'],text=True)})
 (root/(prefix+'-result.json')).write_text(json.dumps(record,indent=2)+'\n');active.unlink(missing_ok=True);lock.close();print(json.dumps(record),flush=True)
raise SystemExit(exitcode if before==after else 96)
