"""Offline layout regression checks. All addresses and identities are fictional."""
import os, sys
from pathlib import Path
os.environ.update(QT_QPA_PLATFORM="offscreen",QT_QUICK_BACKEND="software",QT_QUICK_CONTROLS_STYLE="Basic")
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from PySide6.QtQuick import QQuickWindow
from PySide6.QtTest import QTest
from PySide6.QtCore import QPoint
from main import *
app=QGuiApplication([])
api=Controller()
api.timer.stop()
engine=QQmlApplicationEngine()
engine.rootContext().setContextProperty("api",api)
engine.rootContext().setContextProperty("homeUrl",QUrl.fromLocalFile('/tmp'))
engine.load(str(ROOT/'Main.qml'))
win=engine.rootObjects()[0]
peers={str(i):dict(HostName=name,OS=system,UserID=1,Online=i<3,ExitNodeOption=i==1,
                   TailscaleIPs=['100.80.0.'+str(i+2)],DNSName=name+'.example.test') for i,(name,system) in enumerate([
    ('studio-mini','macOS'),('alpine','linux'),('pixel-9','android'),('workstation','windows'),('travel-pad','iOS')])}
me=dict(HostName='denial',OS='linux',UserID=1)
status=dict(BackendState='NeedsLogin',Self=me)
def shot(name,width,height,tab,dark):
    win.resize(width,height)
    api.colors.emit(dark)
    api.status.emit(snapshot(status,{'CorpDNS':True}))
    win.go(tab)
    QTest.qWait(320)
    if tab==1 and width>=980:
        QTest.mouseClick(win,Qt.LeftButton,Qt.NoModifier,QPoint(320,224))
        QTest.qWait(230)
    im=win.grabWindow()
    assert im.width()==width and im.height()==height
    assert im.save('/tmp/dentail-'+name+'.png')
shot('login',320,620,0,False)
status.update(BackendState='Running',Peer=peers,User={'1':{'LoginName':'alex@example.test'}},CurrentTailnet={'Name':'studio.example.test'})
me.update(TailscaleIPs=['100.80.0.1'],Online=True)
shot('phone',390,844,0,True)
shot('tablet',800,960,3,False)
shot('desktop',1280,740,1,True)
shot('landscape',700,360,2,False)
shot('narrow',346,690,1,False)
print('6 layouts rendered')
