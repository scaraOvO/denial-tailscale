"""Real Qt clicks, with the CLI and browser replaced by in-memory recorders."""
import os, sys
from pathlib import Path
os.environ.update(QT_QPA_PLATFORM="offscreen", QT_QUICK_BACKEND="software", QT_QUICK_CONTROLS_STYLE="Basic")
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from PySide6.QtQuick import QQuickWindow
from PySide6.QtTest import QTest
from PySide6.QtCore import QPoint, Qt, QUrl, Slot
from main import Controller, QGuiApplication, QQmlApplicationEngine, ROOT, snapshot

class Probe(Controller):
    @Slot(str,str,str,result=bool)
    def run(self, action, value, path):
        calls.append(action)
        return True

    @Slot(str)
    def browse(self, url):
        calls.append("browser")

calls=[]
app=QGuiApplication([])
api=Probe()
api.timer.stop()
engine=QQmlApplicationEngine()
engine.rootContext().setContextProperty("api",api)
engine.rootContext().setContextProperty("homeUrl",QUrl.fromLocalFile('/tmp'))
engine.load(str(ROOT/'Main.qml'))
w=engine.rootObjects()[0]
w.resize(390,844)
def click(tab,y,expected):
    w.go(tab)
    QTest.qWait(230)
    QTest.mouseClick(w,Qt.LeftButton,Qt.NoModifier,QPoint(175,y))
    QTest.qWait(60)
    assert calls==[expected],(tab,expected,calls)
    calls.clear()
api.status.emit(snapshot({"BackendState":"NeedsLogin"},{}))
click(0,253,"up")
api.link.emit("https://login.tailscale.com/a/EXAMPLE")
assert calls==["browser"]
calls.clear()
click(0,253,"browser")
api.finished.emit()
click(3,140,"up")
api.finished.emit()
api.status.emit(snapshot({"BackendState":"Running"},{}))
click(0,253,"down")
print("Login, browser handoff, retry, settings and disconnect passed")
