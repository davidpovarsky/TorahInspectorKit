import pathlib,subprocess,json,hashlib,datetime,re,xml.etree.ElementTree as ET,tarfile
root=pathlib.Path('/Users/m1/builds/pro02-torah-20261202');repo=root/'TorahCorpusKit';prefix='kit-search-native-r1'
sha=lambda b:hashlib.sha256(b).hexdigest()
r=json.loads((root/(prefix+'-result.json')).read_text());s=json.loads((root/'kit-search-source-r1.json').read_text());phase=r['phases'][0]
assert r['exit']==97 and r['runner_error']=="AssertionError('Actual suite count is not the nine selected methods')"
assert len(r['phases'])==1 and phase['exit']==0
assert r['source_inputs_unchanged'] and r['head_unchanged'] and not r['tracked_status'] and not r['changed_inputs'] and r['own_marker_removed']
assert r['source_sha']==s['source']=='3fb9b701af7a31f6d04dc914b127ac92ac15ecfb' and r['source_tree']==s['tree']=='c4706f138f145c32aecdfc43f6bf37b24bcee52d'
assert len(s['inputs'])==r['source_input_count']==48
expected=r['expected_cases'];assert len(expected)==len(set(expected))==9
log=(root/(prefix+'.log')).read_bytes();assert sha(log)==phase['log_sha256']=='3579d058917120752d06cd23ee5ab36c4226ea1931ea972ffae67a6953a03212'
raw=log.decode();named=re.findall(r'\bTest ([A-Za-z][A-Za-z0-9_]*)\(\) passed',raw)
assert sorted(named)==sorted(expected)==sorted(phase['actual_passed']) and len(named)==9
counts=[int(x) for x in re.findall(r'Test run with (\d+) tests?(?: in \d+ suites?)? passed',raw)]
assert counts==phase['actual_suite_counts']==[5,4] and sum(counts)==9
xml=root/(prefix+'-swift-testing.xml');blob=xml.read_bytes();assert sha(blob)=='f95247c1a05b76b5e0967fbdae355e3841ae2f103023ffaa4b308983a631d9e7'
tests=list(ET.fromstring(blob).iter('testcase'));actual=[t.attrib['name'][:-2] if t.attrib['name'].endswith('()') else t.attrib['name'] for t in tests]
assert sorted(actual)==sorted(expected) and len(tests)==9
assert all(not list(t.iter('failure')) and not list(t.iter('error')) and not list(t.iter('skipped')) for t in tests)
assert len(phase['xml_records'])==1 and phase['xml_records'][0]['sha256']==sha(blob)
def git(*a):return subprocess.check_output(['git','-C',str(repo),*a])
assert git('rev-parse','HEAD').decode().strip()==r['source_sha'] and not git('diff','--name-only','HEAD').strip()
for f in s['inputs']:
 b=(repo/f['path']).read_bytes();assert len(b)==f['bytes'] and sha(b)==f['sha256'];assert b==git('show',r['source_sha']+':'+f['path'])
bs=[]
for f in (root/'.build-kit-unified-search').glob('**/*.xctest/Contents/MacOS/*'):
 if f.is_file():bs.append({'path':str(f),'bytes':f.stat().st_size,'sha256':sha(f.read_bytes())})
assert len(bs)==1,bs
q={'schema':'pro02.native-original-kit9-root-qualification/1','qualified_at':datetime.datetime.now(datetime.timezone.utc).isoformat(),'status':'PASS','source_sha':r['source_sha'],'source_tree':r['source_tree'],'job_id':'job_1e04d4d0b0cb','started':r['started'],'completed':r['completed'],'native_exit':phase['exit'],'literal_wrapper_exit':r['exit'],'wrapper_failure':r['runner_error'],'reason':'Original raw output reports 5 UI plus 4 Core methods in separate Swift Testing runs. Their sum, all nine distinct named method receipts and actual XML cases agree. Original wrapper incorrectly required [9] instead of [5,4]. No source, original result, XML or test changed; no native rerun.','raw_log_sha256':sha(log),'xml_sha256':sha(blob),'passed_methods':expected,'method_count':9,'failures':0,'skips':0,'native_seconds':phase['seconds'],'source_input_count':48,'all_physical_inputs_match_published_git':True,'source_inputs_unchanged':True,'binary':bs[0],'scope':r['scope'],'aggregate':'105 distinct P2 XCTest/Swift Testing methods + 10 separate standalone controls; inherited96+10 not rerun','not_covered':['live Sefaria/API','actual full corpus/native Zayit engine','full App assembly/UI','physical device/App Group provisioning','genuine managed document/authenticated session','atomic writer/AI live model execution']}
qp=root/(prefix+'-qualification.json');qp.write_text(json.dumps(q,indent=2)+'\n')
files=[root/'kit-search-source-r1.json']+[root/(prefix+x) for x in ['-inputs.json','-launch.json','-result.json','.log','-swift-testing.xml','-qualification.json']]
assert all(f.is_file() for f in files)
manifest={'schema':'pro02.native-kit9-evidence-manifest/1','files':[{'path':f.name,'bytes':f.stat().st_size,'sha256':sha(f.read_bytes())} for f in files]}
mp=root/'kit-search-native9-manifest.json';mp.write_text(json.dumps(manifest,indent=2)+'\n');files.append(mp)
archive=root/'kit-search-native9-evidence.tar.gz'
with tarfile.open(archive,'w:gz') as t:
 for f in files:t.add(f,arcname=f.name)
print(json.dumps({'qualification':q,'qualification_path':str(qp),'qualification_sha256':sha(qp.read_bytes()),'manifest_sha256':sha(mp.read_bytes()),'archive':str(archive),'archive_bytes':archive.stat().st_size,'archive_sha256':sha(archive.read_bytes())}))
