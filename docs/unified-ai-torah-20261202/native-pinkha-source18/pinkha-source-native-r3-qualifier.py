import pathlib,json,hashlib,re,xml.etree.ElementTree as ET,datetime,subprocess
root=pathlib.Path('/Users/m1/builds/pro02-torah-20261202');prefix='pinkha-source-native-r3'
r=json.loads((root/(prefix+'-result.json')).read_text());s=json.loads((root/'pinkha-source-native-r2-source.json').read_text())
sha=lambda b:hashlib.sha256(b).hexdigest()
assert r['runner_exit']==0 and len(r['phases'])==1 and r['phases'][0]['native_exit']==0 and r['source_inputs_unchanged_after_original_lock_restore']
phase=r['phases'][0];raw=pathlib.Path(phase['log']).read_bytes();assert sha(raw)==phase['log_sha256']
text=raw.decode();actual=[]
for line in text.splitlines():
 m=re.match(r'^✔ Test (\w+)\([^)]*\)(?: with (\d+) test cases)? passed',line)
 if m:actual.append({'method':m.group(1),'invocations':int(m.group(2) or 1)})
expected=r['expected_methods'];assert len(actual)==18 and set(x['method'] for x in actual)==set(expected)
assert sum(x['invocations'] for x in actual)==30
xml_methods=[]
for witness in phase['xml_records']:
 p=pathlib.Path(witness['path']);b=p.read_bytes();assert sha(b)==witness['sha256']
 for t in ET.fromstring(b).iter('testcase'):
  assert not t.findall('failure') and not t.findall('error') and not t.findall('skipped')
  xml_methods.append({'method':t.attrib['name'].split('(')[0],'class':t.attrib['classname']})
assert len(xml_methods)==18 and {x['method'] for x in xml_methods}==set(expected)
assert sum(int(x) for x in re.findall(r'Test run with (\d+) tests?(?: in \d+ suites?)? passed',text))==18
for label,info in s['checkouts'].items():
 def g(*a):return subprocess.check_output(['git','-C',info['path'],*a],text=True).strip()
 assert g('rev-parse','HEAD')==info['head'] and g('rev-parse','HEAD^{tree}')==info['tree'] and not g('diff','--name-only','HEAD')
 for f in (x for x in s['inputs'] if x['checkout']==label):
  b=(pathlib.Path(info['path'])/f['path']).read_bytes()
  blob=hashlib.sha1(b'blob '+str(len(b)).encode()+b'\x00'+b).hexdigest()
  assert sha(b)==f['sha256'] and blob==f['git_blob']==g('rev-parse','HEAD:'+f['path'])
assert len(s['inputs'])==414
assert len(r['test_binaries'])==2
for f in r['test_binaries']:
 p=pathlib.Path(f['path']);assert p.stat().st_size==f['bytes'] and sha(p.read_bytes())==f['sha256']
locks=r['actual_solver_locks'];assert len(locks)==1
pins=locks[0]['pins']['pins'];assert len(pins)==1 and pins[0]['identity']=='zstd' and pins[0]['state']['revision']=='f8745da6ff1ad1e7bab384bd1f9d742439278e99'
for attempt in ['r1','r2']:
 old=json.loads((root/('pinkha-source-native-'+attempt+'-result.json')).read_text());assert old['runner_exit']==1
 if attempt=='r1':assert len(old['phases'])==1 and old['phases'][0]['native_exit']==1 and not old['phases'][0]['passed_method_lines']
 else:assert not old['phases']
record={'qualified_at':datetime.datetime.now(datetime.timezone.utc).isoformat(),'status':'PASS','public_source':r['source_sha'],'tree':r['source_tree'],'distinct_methods':18,'actual_invocations':30,'xml_representation':'18 method-level testcases; parameter invocation totals are actual raw native method summaries, not30 XML rows.','actual_methods':actual,'xml_methods':xml_methods,'raw_sha256':phase['log_sha256'],'xml_sha256':phase['xml_records'][0]['sha256'],'duration_seconds':phase['seconds'],'source_ledger_sha256':r['source_ledger_sha256'],'physical_input_count':414,'every_physical_input_matches_public_git_blob':True,'original_test_binary_count':2,'test_binaries':r['test_binaries'],'actual_original_zstd_pin':pins[0],'retained_failures':['R1 native compiler failed on3 missing inner try tokens before any tests; corrected fixture only.','R2 preparation mkdir refused existing owned scratch before Swift; original receipt retained.'],'scope':r['scope'],'reuse':'Prior105 methods+10 standalone producer controls remain reused as previously scoped; this adds18 methods, for123+10. No previous cohort executed.'}
out=root/'pinkha-source-native-r3-qualification.json';out.write_text(json.dumps(record,indent=2)+'\n')
(root/'pinkha-source-native-r3-qualifier.py').write_bytes(pathlib.Path(__file__).read_bytes())
print(json.dumps({'status':'PASS','methods':18,'invocations':30,'source':r['source_sha'],'qualification':str(out),'qualification_sha256':sha(out.read_bytes()),'raw':phase['log_sha256'],'xml':phase['xml_records'][0]['sha256'],'inputs':414}),flush=True)
