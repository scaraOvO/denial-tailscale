#!/usr/bin/python3
import json
import os
import re
import subprocess
import sys
import threading
from pathlib import Path
from PySide6.QtCore import QObject, Signal, Slot, QTimer, QUrl, Qt
from PySide6.QtGui import QGuiApplication, QDesktopServices, QIcon
from PySide6.QtQml import QQmlApplicationEngine
from core import snapshot, appearance, arguments, auth_url, ping_result

ROOT = Path(__file__).resolve().parent
CLI = "/usr/bin/tailscale"


def read_json(*args):
    r = subprocess.run([CLI,*args],capture_output=True,timeout=6)
    return json.loads(r.stdout)


def safe_error(msg):
    if "access denied" in msg.lower() or "permission denied" in msg.lower():
        return "权限不足，请在设置中查看操作员授权说明。"
    return re.sub(r'https?://\S+', '[链接]',msg.strip())[:360] or "操作未完成"


class Controller(QObject):
    status = Signal("QVariantMap")
    colors = Signal(bool)
    result = Signal(str,str)
    profiles = Signal("QVariantList")
    link = Signal(str)
    finished = Signal()
    def __init__(self):
        super().__init__()
        self.reading=False
        self.busy=False
        self.theme=None
        self.previous=None
        self.finished.connect(self.complete)
        self.timer=QTimer(self,interval=2500)
        self.timer.timeout.connect(self.refresh)
        self.timer.start()

    @Slot()
    def complete(self):
        self.busy=False
        self.refresh()

    @Slot()
    def refresh(self):
        mode=appearance()
        dark=QGuiApplication.styleHints().colorScheme()==Qt.ColorScheme.Dark
        if mode in ("dark","preferdark","light","preferlight"):
            dark="dark" in mode
        if dark!=self.theme:
            self.theme=dark
            self.colors.emit(dark)
        if self.reading:return
        self.reading=True
        def poll():
            try:
                s=read_json("status","--json")
                try:p=read_json("debug","prefs")
                except (OSError,ValueError,subprocess.TimeoutExpired):p={}
                data=snapshot(s,p)
                if data!=self.previous:
                    self.previous=data
                    self.status.emit(data)
            except (OSError,ValueError,subprocess.TimeoutExpired):
                self.previous=None
                self.status.emit(snapshot({"BackendState":"Unavailable"},{}))
            finally:self.reading=False
        threading.Thread(target=poll,daemon=True).start()

    @Slot(str)
    def copy(self,text):
        QGuiApplication.clipboard().setText(text)

    @Slot(str)
    def browse(self,url):
        if auth_url(url)==url and url:
            QDesktopServices.openUrl(QUrl(url))
        elif url in ("https://login.tailscale.com/admin/machines","https://tailscale.com/docs/"):
            QDesktopServices.openUrl(QUrl(url))

    @Slot(str)
    def folder(self,path):
        if path=="downloads":
            p=Path.home()/"Downloads/Taildrop"
            p.mkdir(parents=True,exist_ok=True)
            QDesktopServices.openUrl(QUrl.fromLocalFile(str(p)))

    @Slot(str,str,str,result=bool)
    def run(self,action,value,path):
        if self.busy:return False
        self.busy=True
        threading.Thread(target=self.worker,args=(action,value,path),daemon=True).start()
        return True

    def worker(self,action,value,path):
        try:
            if action=="receive":
                dest=Path.home()/"Downloads/Taildrop"
                dest.mkdir(parents=True,exist_ok=True)
                before=set(dest.iterdir())
            args=arguments(action,value,QUrl(path).toLocalFile())
            for privileged in (False,True):
                cmd=(["/usr/bin/pkexec"] if privileged else [])+[CLI]+args
                data=[]
                with subprocess.Popen(cmd,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,
                                      text=True,errors="replace") as proc:
                    for line in proc.stdout:
                        if action in ("up","login") and (url:=auth_url(line)):
                            self.link.emit(url)
                        if len(data)<150:data.append(line)
                    rc=proc.wait()
                out="".join(data)
                # Never open a user-selected path or run diagnostics as root.
                if not rc or privileged or action in ("send","receive","netcheck","ping"):break
                if not any(s in out.lower() for s in ("access denied","permission denied","must be root","sudo tailscale","not authorized")):break
            if action=="ping":
                self.result.emit(*ping_result(out,rc))
            elif rc:
                self.result.emit("操作未完成",safe_error(out))
            elif action=="profiles":self.profiles.emit(json.loads(out))
            elif action=="netcheck":self.result.emit("网络检测",out.strip()[:2400])
            elif action=="receive":self.result.emit("",f"新接收 {len(set(dest.iterdir())-before)} 个文件")
            else:self.result.emit("","发送完成" if action=="send" else "操作完成")
        except (ValueError,OSError) as e:self.result.emit("操作未完成",safe_error(str(e)))
        finally:self.finished.emit()


if __name__=="__main__":
    os.environ.setdefault("QT_QUICK_BACKEND","software")
    os.environ["QT_QUICK_CONTROLS_STYLE"]="Basic"
    app=QGuiApplication(sys.argv)
    app.setDesktopFileName("io.github.scaraOvO.DenTail")
    app.setApplicationName("DenTail")
    app.setWindowIcon(QIcon(str(ROOT/"dentail.png")))
    backend=Controller()
    engine=QQmlApplicationEngine()
    engine.rootContext().setContextProperty("api",backend)
    engine.rootContext().setContextProperty("homeUrl",QUrl.fromLocalFile(str(Path.home())))
    engine.load(str(ROOT/"Main.qml"))
    if not engine.rootObjects():sys.exit(1)
    backend.refresh()
    sys.exit(app.exec())
