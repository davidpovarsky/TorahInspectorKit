import pathlib,subprocess,json,hashlib,datetime,xml.etree.ElementTree as ET,re,zipfile
r=pathlib.Path('/Users/m1/builds/pro02-torah-20261202')
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def g(repo,*a):
 p=subprocess.run(['git','-C',str(repo),*a],capture_output=True,timeout=40);assert p.returncode==0,p.stderr.decode();return p.stdout
def qualify_inputs(name,repo,commit,tree):
 j=json.loads((r/name).read_text());fs=j['inputs'];assert g(repo,'rev-parse','HEAD').decode().strip()==commit;assert g(repo,'rev-parse','HEAD^{tree}').decode().strip()==tree
 for f in fs:
  p=repo/f['path'];b=p.read_bytes();assert hashlib.sha256(b).hexdigest()==f['sha256'],f['path'];assert b==g(repo,'show',commit+':'+f['path']),f['path']
 return len(fs)
rootsha='541e120f0371385bc4e4f2eaa93915d22740b980';roottree='b88e2fdee9b89cbc44effe4432b23c1ccc039393'
kitsha='96c94e6d730516982fc51bbdaaf78a0a2ce46963';kittree='f3aae12b79f3b9afd5b4e9602261c0b83bded595'
prodsha='9b8c35c5ce73c0919bb1e18da02b2a58bc05121f';prodtree='439750f1b16ed250155a2a1fca36f69361383fd3'
a=json.loads((r/'native-root-retirement-r2-qualification.json').read_text())
assert sha(r/'native-root-retirement-r2-qualification.json')=='77edcb5066dc6ff29ab5272ad3dcb46f7277bc913f4fd6761eedd14c2e46ca11'
assert a['methods']==3 and a['failures']==0 and a['skips']==0 and a['original_wrapper_exit']==97 and not a['reexecuted']
assert qualify_inputs('native-root-retirement-r2-inputs.json',r/'MaktabahRoot',rootsha,roottree)==231
assert sha(r/'native-root-retirement-r2.log')=='e2df78cf1b2362e9155aface096f7384bde4368acf0d779c17809dae0d1c9464'
assert len(ET.parse(r/'native-root-retirement-r2-swift-testing.xml').getroot().findall('.//testcase'))==0
kj=json.loads((r/'paired-kit-native-r1-result.json').read_text());assert kj['exit']==0 and kj['source_inputs_unchanged'] and kj['head_unchanged']
assert qualify_inputs('paired-kit-native-r1-inputs.json',r/'TorahCorpusKit',kitsha,kittree)==44
kx=ET.parse(r/'paired-kit-native-r1-swift-testing.xml').getroot();cases=kx.findall('.//testcase')
expected=kj['expected_cases'];assert len(cases)==4 and set(c.attrib['name'].removesuffix('()') for c in cases)==set(expected)
assert not kx.findall('.//failure') and not kx.findall('.//error') and not kx.findall('.//skipped')
kl=r/'paired-kit-native-r1.log';assert sha(kl)==kj['phases'][0]['log_sha256']
for name in expected:assert re.search(r'Test '+re.escape(name)+r'\(\) passed',kl.read_text()),name
pj=json.loads((r/'paired-producer-native-r2-result.json').read_text());assert pj['exit']==0 and pj['source_inputs_unchanged']
assert qualify_inputs('paired-producer-source-r2.json',r/'MaktabahPairedProducer',prodsha,prodtree)==20
assert len(pj['compiler_inputs'])==7 and len(pj['phases'])==2 and all(x['exit']==0 for x in pj['phases'])
pl=r/'paired-producer-native-r2-controls.log';records=[json.loads(s) for s in pl.read_text().splitlines() if s.lstrip().startswith('{')]
nonjson=[s for s in pl.read_text().splitlines() if s.strip() and not s.lstrip().startswith('{')]
assert len(nonjson)==1 and 'ITorahSharedContainer: Committed corpus backups retained for recovery:' in nonjson[0]
assert [x['case'] for x in records if x.get('status')=='PASS']==pj['expected_cases']
summary=records[-1];assert summary['passed']==7 and summary['failed']==0 and summary['skipped']==0 and summary['actual_process_crash_control_selected'] and summary['two_process_reader_control_selected']
assert not summary['real_corpus'] and not summary['native_index_engine'] and not summary['signed_device'] and not summary['power_loss']
assert sha(pl)==pj['phases'][1]['log_sha256'];assert sha(pathlib.Path(pj['phases'][1]['command'][0]))==pj['phases'][1]['binary_sha256']
original=pathlib.Path(pj['helper_transform']['source']).read_bytes();transformed=pathlib.Path(pj['helper_transform']['compiler_input']).read_bytes()
assert original.count(b'@main')==1 and original.replace(b'@main\n',b'',1)==transformed
r1=json.loads((r/'paired-producer-native-r1-result.json').read_text());assert r1['exit']==1 and len(r1['phases'])==1 and r1['phases'][0]['exit']==1
assert sha(r/'paired-producer-native-r1-compile.log')==r1['phases'][0]['log_sha256']
collector_failure=json.loads("{\"ok\":false,\"interpreter\":\"python3\",\"sudo\":false,\"cwd\":null,\"cleanup\":false,\"command\":[\"python3\",\"/Users/m1/sentinelx/uploads/.sentinelx_uploads/script_job_2f8b131094fc4e3b8d0f16c3bb550a25/audit-native96-plus10.py\"],\"output\":\"Traceback (most recent call last):\\n  File \\\"/Users/m1/sentinelx/uploads/.sentinelx_uploads/script_job_2f8b131094fc4e3b8d0f16c3bb550a25/audit-native96-plus10.py\\\", line 30, in <module>\\n    pl=r/'paired-producer-native-r2-controls.log';records=[json.loads(s) for s in pl.read_text().splitlines() if s.strip()]\\n  File \\\"/Users/m1/sentinelx/uploads/.sentinelx_uploads/script_job_2f8b131094fc4e3b8d0f16c3bb550a25/audit-native96-plus10.py\\\", line 30, in <listcomp>\\n    pl=r/'paired-producer-native-r2-controls.log';records=[json.loads(s) for s in pl.read_text().splitlines() if s.strip()]\\n  File \\\"/Applications/Xcode.app/Contents/Developer/Library/Frameworks/Python3.framework/Versions/3.9/lib/python3.9/json/__init__.py\\\", line 346, in loads\\n    return _default_decoder.decode(s)\\n  File \\\"/Applications/Xcode.app/Contents/Developer/Library/Frameworks/Python3.framework/Versions/3.9/lib/python3.9/json/decoder.py\\\", line 340, in decode\\n    raise JSONDecodeError(\\\"Extra data\\\", s, end)\\njson.decoder.JSONDecodeError: Extra data: line 1 column 5 (char 4)\",\"duration\":2.89,\"returncode\":1,\"script_path\":\"/Users/m1/sentinelx/uploads/.sentinelx_uploads/script_job_2f8b131094fc4e3b8d0f16c3bb550a25/audit-native96-plus10.py\",\"workdir\":\"/Users/m1/sentinelx/uploads/.sentinelx_uploads/script_job_2f8b131094fc4e3b8d0f16c3bb550a25\",\"hub_request_id\":\"hreq_0fe2f5aca1b34f29\"}")
(r/'native96-plus10-audit-r1-result.json').write_text(json.dumps(collector_failure,indent=2,sort_keys=True)+'\n')
(r/'native96-plus10-audit-r1.py').write_bytes(pathlib.Path(collector_failure['script_path']).read_bytes())
(r/'native96-plus10-audit-r2.py').write_bytes(pathlib.Path(__file__).read_bytes())
report={'audit_r1_collector_failure':'Non-JSON expected cleanup-retention diagnostic; original raw log and failed collector result retained. Parser now validates the one original diagnostic separately.', 'at':datetime.datetime.now(datetime.timezone.utc).isoformat(),'read_only_qualification':True,'tests_reexecuted':False,'component_methods':7,'standalone_controls':7,'total_p2_methods':96,'total_p2_standalone':10,'root':{'source':rootsha,'tree':roottree,'inputs':231,'native_methods':3,'wrapper_exit':97,'audit':sha(r/'native-root-retirement-r2-qualification.json'),'xml_testcases':0,'scope':'Original root-retirement bookkeeping; actual full App integration files are witnesses, not compiled here.'},'kit':{'source':kitsha,'tree':kittree,'inputs':44,'native_methods':4,'xml':sha(r/'paired-kit-native-r1-swift-testing.xml'),'log':sha(kl)},'paired_producer':{'source':prodsha,'tree':prodtree,'physical_inputs':20,'compiler_inputs':7,'standalone_controls':7,'log':sha(pl),'binary':pj['phases'][1]['binary_sha256'],'retained_r1_compile_failure':sha(r/'paired-producer-native-r1-compile.log'),'scope':pj['scope']},'application_device_acceptance':False,'real_corpus_native_index_acceptance':False}
audit=r/'native96-plus10-incremental-qualification.json';assert not audit.exists();audit.write_text(json.dumps(report,indent=2,sort_keys=True)+'\n')
names=[
'native-root-retirement-r1-inputs.json','native-root-retirement-r1-result.json',
'native-root-retirement-r2-inputs.json','native-root-retirement-r2-launch.json','native-root-retirement-r2-qualification.json','native-root-retirement-r2-result.json','native-root-retirement-r2-swift-testing.xml','native-root-retirement-r2.log',
'paired-kit-native-r1-inputs.json','paired-kit-native-r1-launch.json','paired-kit-native-r1-result.json','paired-kit-native-r1-swift-testing.xml','paired-kit-native-r1.log',
'paired-producer-native-r1-compile.log','paired-producer-native-r1-input.json','paired-producer-native-r1-launch.json','paired-producer-native-r1-result.json','paired-producer-source-r1.json',
'paired-producer-native-r2-compile.log','paired-producer-native-r2-controls.log','paired-producer-native-r2-input.json','paired-producer-native-r2-launch.json','paired-producer-native-r2-result.json','paired-producer-source-r2.json',
audit.name,'native96-plus10-audit-r1-result.json','native96-plus10-audit-r1.py','native96-plus10-audit-r2.py']
manifest={'at':report['at'],'files':[{'path':n,'bytes':(r/n).stat().st_size,'sha256':sha(r/n)} for n in names]}
mp=r/'native96-plus10-incremental-manifest.json';assert not mp.exists();mp.write_text(json.dumps(manifest,indent=2,sort_keys=True)+'\n');names.append(mp.name)
archive=r/'native96-plus10-incremental-evidence.zip';assert not archive.exists()
with zipfile.ZipFile(archive,'w',compression=zipfile.ZIP_DEFLATED,compresslevel=9) as z:
 for n in names:z.write(r/n,n)
with zipfile.ZipFile(archive) as z:
 assert len(z.namelist())==len(names)
 for f in manifest['files']:assert hashlib.sha256(z.read(f['path'])).hexdigest()==f['sha256']
print(json.dumps({'qualification':report,'audit':{'path':str(audit),'bytes':audit.stat().st_size,'sha256':sha(audit)},'archive':{'path':str(archive),'members':len(names),'bytes':archive.stat().st_size,'sha256':sha(archive)},'manifest_sha256':sha(mp)},ensure_ascii=False))
