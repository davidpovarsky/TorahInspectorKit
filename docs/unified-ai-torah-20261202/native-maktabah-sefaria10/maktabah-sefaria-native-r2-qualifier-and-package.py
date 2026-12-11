import pathlib,json,hashlib,re,xml.etree.ElementTree as ET,datetime,subprocess,os,tarfile
root=pathlib.Path('/Users/m1/builds/pro02-torah-20261202');prefix='maktabah-sefaria-native-r2'
r=json.loads((root/(prefix+'-result.json')).read_text());s=json.loads((root/(prefix+'-source.json')).read_text());repo=pathlib.Path(s['repo'])
sha=lambda b:hashlib.sha256(b).hexdigest()
def g(*a):return subprocess.check_output(['git','-C',str(repo),*a],text=True).strip()
assert r['runner_exit']==0 and len(r['phases'])==1 and r['phases'][0]['native_exit']==0 and r['inputs_unchanged']
phase=r['phases'][0];raw=pathlib.Path(phase['log']).read_bytes();assert sha(raw)==phase['log_sha256']
text=raw.decode();actual=[]
for line in text.splitlines():
 m=re.match(r'^✔ Test (\w+)\([^)]*\)(?: with (\d+) test cases)? passed',line)
 if m:actual.append({'method':m.group(1),'invocations':int(m.group(2) or 1)})
assert len(actual)==10 and {x['method'] for x in actual}==set(r['expected_methods']) and sum(x['invocations'] for x in actual)==25
xml_methods=[]
for witness in phase['xml_records']:
 p=pathlib.Path(witness['path']);b=p.read_bytes();assert sha(b)==witness['sha256']
 for t in ET.fromstring(b).iter('testcase'):
  assert not t.findall('failure') and not t.findall('error') and not t.findall('skipped')
  xml_methods.append({'method':t.attrib['name'].split('(')[0],'class':t.attrib['classname']})
assert len(xml_methods)==10 and {x['method'] for x in xml_methods}==set(r['expected_methods'])
assert sum(int(x) for x in re.findall(r'Test run with (\d+) tests?(?: in \d+ suites?)? passed',text))==10
assert g('rev-parse','HEAD')==s['source'] and g('rev-parse','HEAD^{tree}')==s['tree'] and not g('diff','--name-only','HEAD')
for f in s['physical_inputs']:
 b=(repo/f['path']).read_bytes();blob=hashlib.sha1(b'blob '+str(len(b)).encode()+b'\x00'+b).hexdigest()
 assert sha(b)==f['sha256'] and blob==f['git_blob']==g('rev-parse','HEAD:'+f['path'])
for f in s['source_symlinks']:
 p=repo/f['path'];assert p.is_symlink() and os.readlink(p)==f['target'] and str(p.resolve())==str(repo/f['resolved_path'])
 b=os.readlink(p).encode();blob=hashlib.sha1(b'blob '+str(len(b)).encode()+b'\x00'+b).hexdigest()
 assert sha(b)==f['sha256'] and blob==f['git_blob']==g('rev-parse','HEAD:'+f['path']) and g('ls-tree','HEAD','--',f['path']).split()[0]=='120000'
assert len(s['physical_inputs'])==15 and len(s['source_symlinks'])==13 and len(r['test_binaries'])==1
for f in r['test_binaries']:
 p=pathlib.Path(f['path']);assert p.stat().st_size==f['bytes'] and sha(p.read_bytes())==f['sha256']
old=json.loads((root/'maktabah-sefaria-native-r1-result.json').read_text())
assert old['runner_exit']==1 and old['phases'][0]['native_exit']==1 and not old['phases'][0]['passed_method_lines']
record={'qualified_at':datetime.datetime.now(datetime.timezone.utc).isoformat(),'status':'PASS','public_source':r['source'],'tree':r['tree'],'distinct_methods':10,'actual_invocations':25,'xml_representation':'10 method-level XML cases; expanded invocation counts verified against actual native method summaries.','actual_methods':actual,'xml_methods':xml_methods,'raw_sha256':phase['log_sha256'],'xml_sha256':phase['xml_records'][0]['sha256'],'duration_seconds':phase['seconds'],'source_ledger_sha256':r['source_ledger_sha256'],'physical_inputs':15,'original_source_links':13,'every_input_matches_public_git_blob':True,'test_binaries':r['test_binaries'],'retained_failure':'R1 compiler failure612fc63b before tests: two missing original localization helper source links. R2 adds exact original links only; production/tests/language unchanged.','scope':r['scope'],'reuse':'Prior123 distinct P2 methods +10 standalone controls remain their original scoped evidence; this adds10 methods for133+10. No old cohort executed.'}
q=root/(prefix+'-qualification.json');q.write_text(json.dumps(record,indent=2)+'\n')
(root/(prefix+'-qualifier-and-package.py')).write_bytes(pathlib.Path(__file__).read_bytes())
closed=root/'evidence-maktabah-sefaria10-closed';assert not closed.exists();closed.mkdir()
names=['maktabah-sefaria-native-r1-source.json','maktabah-sefaria-native-r1-stage-result.json','maktabah-sefaria-native-r1-driver.py','maktabah-sefaria-native-r1-launch.json','maktabah-sefaria-native-r1-result.json','maktabah-sefaria-native-r1.log','maktabah-sefaria-native-r2-source.json','maktabah-sefaria-native-r2-stage-result.json','maktabah-sefaria-native-r2-driver.py','maktabah-sefaria-native-r2-launch.json','maktabah-sefaria-native-r2-result.json','maktabah-sefaria-native-r2.log','maktabah-sefaria-native-r2-swift-testing.xml','maktabah-sefaria-native-r2-qualification.json','maktabah-sefaria-native-r2-qualifier-and-package.py']
for name in names:
 src=root/name;assert src.is_file();p=closed/name;p.write_bytes(src.read_bytes());os.chmod(p,src.stat().st_mode&0o777);os.utime(p,ns=(src.stat().st_atime_ns,src.stat().st_mtime_ns))
readme='''# Original Maktabah Sefaria exact-source controls: 10 methods / 25 invocations

Public source665def4ff943240b97a1b3b2197f5f812dbb5476, tree732e987d1a059e8aa40e7a1fe8576fa3a0567fb1.
Actual native10.189523s, 2026-12-02 10:04:06–10:04:16UTC. Native/runner exit0;10 methods/25 actual invocations;0failure/0skip. XML records10 method-level cases; actual expanded counts are in raw method summaries.
All15 physical inputs and13 original relative source links match immutable Git mode/blob/content. The actual original test binary is hashed. Original package language mode5 and source symlinks retained; no copied engine or replacement declarations.

## Scope
The focused package compiles13 original app production files, including existing HTTPClient, RemoteStore, canonical metadata models, navigation/formatter/localization and library types. Constructed URLProtocol fixtures cover exact named editions/actual language, canonical segment and section metadata, real-address section traversal with holes, cross-section/cyclic/incomplete refusal, original Boolean continuation, metadata-only search/raw-row pagination, warning/partial/contradictory empty-page refusal, genuine original cancellation/transient generation fences and post-receipt bounds.
The corrected existing bad-search parameter invokes both exact and lower-bound positive-total shapes. It is one expanded test invocation with both checks.

## Retained failure
R1 failed compilation before any test because the harness omitted2 original localization helper links already present in the established original Sefaria Apple source lists. Raw failure612fc63b, original inputs/runner/result retained. R2 adds those actual originals via relative symlinks;13 production files, test assertions, manifest and language mode remain byte-identical to publicc331. The compactMap error disappeared after the actual dependencies were provided; production was not modified to hide the missing closure.

## Boundaries
No live Sefaria API or latency/production benchmark was exercised. Response caps are post-receipt checks, not transport-allocation limits. Exact section addressing can need up to100 sequential metadata hops; real network performance remains open.
No native UI/App integration, actual corpus/Zayit install, authenticated managed document, atomic quote writer, signed AppGroup, physical device or release acceptance follows from these controls.
Prior123 methods plus10 separate standalone controls are preserved; cumulative P2 is133 distinct methods plus10 standalone controls, without rerunning old cohorts.
MANIFEST.json binds every other exact file's bytes/mode/mtime; failed and successful native output remain unnormalized.
'''
(closed/'README.md').write_text(readme)
manifest={'created':datetime.datetime.now(datetime.timezone.utc).isoformat(),'scope':r['scope'],'members':[]}
for p in sorted(closed.iterdir()):
 b=p.read_bytes();manifest['members'].append({'path':p.name,'bytes':len(b),'sha256':sha(b),'mode':p.stat().st_mode&0o777,'mtime_ns':p.stat().st_mtime_ns})
(closed/'MANIFEST.json').write_text(json.dumps(manifest,indent=2)+'\n')
archive=root/'evidence-maktabah-sefaria10-20261202.tar.gz';assert not archive.exists()
with tarfile.open(archive,'w:gz',format=tarfile.PAX_FORMAT) as tar:
 for p in sorted(closed.iterdir()):tar.add(p,arcname=p.name,recursive=False)
b=archive.read_bytes();receipt={'status':'PASS','methods':10,'invocations':25,'source':r['source'],'qualification_sha256':sha(q.read_bytes()),'raw':phase['log_sha256'],'xml':phase['xml_records'][0]['sha256'],'archive':str(archive),'archive_bytes':len(b),'archive_sha256':sha(b),'members':len(list(closed.iterdir())),'manifest_sha256':sha((closed/'MANIFEST.json').read_bytes())}
(root/'evidence-maktabah-sefaria10-package.json').write_text(json.dumps(receipt,indent=2)+'\n');print(json.dumps(receipt),flush=True)
