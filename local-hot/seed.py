from pathlib import Path
import sqlite3,uuid,time,sys,json
if len(sys.argv) != 2: raise SystemExit('usage: python3 seed.py /absolute/path/to/disposable-test-profile.db')
p=Path(sys.argv[1]).resolve(strict=True)
c=sqlite3.connect(p.as_uri()+'?mode=rw',uri=True)
c.execute('pragma foreign_keys=on')
key=uuid.UUID('43728334-4368-4e3e-bbe3-ef7ccafb8702')
def uid(k):return str(uuid.uuid5(key,k))
now=int(time.time()*1000)
with c:
 assert not c.execute('select 1 from sessions where id=?',(uid("lead"),)).fetchone()
 for name in ['lead','A','B']:
  c.execute('insert into sessions (id,title,created_at,updated_at,agent_kind,orca_role,workspace_kind,working_dir,source) values(?,?,?,?,?,?,?,?,?)',(uid(name),'Local tab timing '+name,now,now,'codex','lead' if name=='lead' else 'worker','dialogue','/private/tmp','desktop'))
 c.execute('insert into orca_teams(id,lead_session_id,created_at,updated_at) values(?,?,?,?)',(uid('team'),uid('lead'),now,now))
 for name in ['A','B']:
  c.execute('insert into orca_workers(id,team_id,session_id,label,role,status,focused,created_at,updated_at) values(?,?,?,?,?,?,?,?,?)',(uid('w'+name),uid('team'),uid(name),'bench-'+name,'Local tab '+name,'error',int(name=='A'),now,now))
  for i in range(120):
   mid=uid(name+str(i));c.execute('insert into messages(id,client_id,session_id,role,content,created_at) values(?,?,?,?,?,?)',(mid,mid,uid(name),'assistant' if i%2 else 'user',f'Worker {name} history entry {i:03} for the local tab switching benchmark.',now-150000+i*1000))
print("Open Local tab timing lead in the test instance.")
