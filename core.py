"""Public view model and narrow command builder. No shell interpolation."""
import ipaddress
import json
import os
import re
from pathlib import Path
from urllib.parse import urlparse


def appearance():
    config = Path(os.getenv("XDG_CONFIG_HOME", Path.home()/".config"))/"denial/settings.json"
    try:
        a = json.loads(config.read_text())["appearance"]
        dark = a.get("glass", {}).get("appearance") or a.get("colorSchemePreference","")
    except (ValueError, KeyError, OSError, TypeError, AttributeError):
        dark = ""
    return dark.lower() if isinstance(dark,str) else ""

def device(p, users):
    ips = p.get("TailscaleIPs") or []
    ip = next((i for i in ips if ':' not in i), next(iter(ips),''))
    dns = p.get("DNSName","").rstrip(".")
    return dict(name=dns.split(".")[0] or p.get("HostName") or ip,
                dns=dns, host=p.get("HostName",""), ip=ip, ips=ips, os=p.get("OS",""),
                online=bool(p.get("Online")), exit=bool(p.get("ExitNodeOption") or p.get("ExitNode")),
                selected=bool(p.get("ExitNode")), relay=p.get("Relay",""),
                last=p.get("LastSeen",""), id=p.get("ID",""),
                user=users.get(str(p.get("UserID")),{}).get("LoginName",""))


def snapshot(status, prefs):
    users = status.get("User") or {}
    me = device(status.get("Self") or {}, users)
    peers = [device(p, users) for p in (status.get("Peer") or {}).values()]
    peers.sort(key=lambda d:(not d["online"],d["name"].casefold()))
    exit_id = prefs.get("ExitNodeID") or (status.get("ExitNodeStatus") or {}).get("ID")
    exit_ip = prefs.get("ExitNodeIP")
    for p in peers:
        if (exit_id and exit_id==p["id"]) or (exit_ip and exit_ip in p["ips"]):
            p.update(selected=True, exit=True)
    return dict(state=status.get("BackendState","Unknown"), me=me, peers=peers,
                version=status.get("Version","").split("-")[0],
                network=(status.get("CurrentTailnet") or {}).get("Name",""),
                warnings=status.get("Health") or [], tun=bool(status.get("TUN")),
                prefs=bool(prefs), dns=bool(prefs.get("CorpDNS")),
                incoming=not prefs.get("ShieldsUp",False), routes=bool(prefs.get("RouteAll")),
                lan=bool(prefs.get("ExitNodeAllowLANAccess")),
                exitName=next((p["name"] for p in peers if p["selected"]),exit_ip or exit_id or ""))


def auth_url(text):
    for url in re.findall(r'https://[^\s"<>]+',text):
        u=urlparse(url)
        if u.netloc in ("login.tailscale.com","controlplane.tailscale.com") and u.path.startswith(("/a/","/admin/","/device/")):
            return url
    return ""


def arguments(action, value="", path=""):
    simple = {"up":["up","--timeout=120s"], "down":["down"], "logout":["logout"],
              "login":["login","--timeout=120s"], "profiles":["switch","--list","--json"],
              "netcheck":["netcheck"], "receive":["file","get","--conflict=rename",str(Path.home()/"Downloads/Taildrop")]}
    if action in simple:
        return simple[action]
    opts={"incoming":"shields-up","dns":"accept-dns","routes":"accept-routes","lan":"exit-node-allow-lan-access"}
    if action in opts and value in ("true","false"):
        on=(value=="true") != (action=="incoming")
        return ["set",f"--{opts[action]}={str(on).lower()}"]
    if action=="exit" and not value:
        return ["set","--exit-node-allow-lan-access=false","--exit-node="]
    if action=="switch" and re.fullmatch(r"[a-zA-Z0-9_-]{1,80}",value) and not value.startswith("-"):
        return ["switch",value]
    if action in ("exit","ping","send"):
        ip = ipaddress.ip_address(value)
        if "%" in value:
            raise ValueError("无效的地址")
        if action=="exit":
            return ["set","--exit-node="+str(ip)]
        if action=="ping":
            return ["ping","--until-direct=false","--c=3",str(ip)]
        f=Path(path)
        if f.is_absolute() and f.is_file():
            return ["file","cp",str(f),str(ip)+":" if ip.version==4 else "["+str(ip)+"]:"]
    raise ValueError("无效操作或文件不可用")


def ping_result(output, returncode):
    """A relayed pong still proves reachability, even when direct discovery fails."""
    lines = output.strip().splitlines()
    replies = [line.strip() for line in lines if line.strip().lower().startswith("pong from ")]
    if not replies:
        return "Ping 未收到回复", output.strip()[:1200] or f"进程退出码 {returncode}"
    relayed = sum(bool(re.search(r" via (?:DERP\(|peer-relay|relay )", line, re.I)) for line in replies)
    direct = any(re.search(r" via (?:\[|\d+\.)", line) for line in replies)
    route = "中继 → 直连" if direct and relayed else "直连" if direct else "中继" if relayed else "已响应"
    details = []
    for i, line in enumerate(replies, 1):
        path = line.partition(" via ")[2]
        if path:
            addr, sep, rtt = path.rpartition(" in ")
            if sep:
                label = addr if addr.startswith("DERP(") else "直连" if re.match(r"\[|\d+\.",addr) else addr
                details.append(f"{i}   {label}   ·   {rtt}")
                continue
        details.append(line)
    count = len(replies)
    summary = f"收到 {count} / 3 次回复"
    if relayed == count:
        summary += "，设备可达，当前未直连。"
    return f"Ping 成功 · {route}", summary+"\n\n"+"\n".join(details)
