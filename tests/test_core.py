from unittest import TestCase
from unittest.mock import patch
from pathlib import Path
from tempfile import TemporaryDirectory
from core import snapshot, appearance, arguments, auth_url


class Tests(TestCase):
    def test_logged_out(self):
        data = snapshot(dict(BackendState="NeedsLogin",Peer=None,Self=None),{})
        self.assertEqual(data["peers"],[])
        self.assertFalse(data["prefs"])
        self.assertNotIn("AuthURL", data)

    def test_exit_and_name(self):
        raw = {"Self": {"UserID":2}, "User":{"2":{"LoginName":"x@example.test"}},
               "Peer":{"a":{"ID":"id","Online":True,"DNSName":"node.example.test.",
               "TailscaleIPs":["fd7a::1","100.88.1.1"]},"b":{"HostName":"a"}}}
        result=snapshot(raw,{"ExitNodeID":"id","ShieldsUp":True})
        self.assertEqual(result["exitName"],"node")
        self.assertEqual(result["peers"][0]["ip"],"100.88.1.1")
        self.assertEqual(result["me"]["user"],"x@example.test")
        self.assertFalse(result["incoming"])

    def test_options(self):
        self.assertEqual(arguments("incoming","true"),["set","--shields-up=false"])
        self.assertEqual(arguments("routes","false"),["set","--accept-routes=false"])
        self.assertIn("--exit-node=", arguments("exit"))
        for a,v in [("ping","--help"),("switch","-a"),("exit","evil;"),("dns","yes"),("other","")]:
            with self.assertRaises(ValueError):
                arguments(a,v)

    def test_login(self):
        url="https://login.tailscale.com/a/EXAMPLE"
        self.assertEqual(auth_url("Visit "+url+"\n"),url)
        for other in ("https://other.example/a/1","http://login.tailscale.com/a/x","https://login.tailscale.com@bad.example/a/x"):
            self.assertFalse(auth_url(other))

    def test_files(self):
        with TemporaryDirectory() as d:
            p=Path(d)/"two words;file"
            p.touch()
            self.assertEqual(arguments("send","100.64.1.1",str(p))[-2:],[str(p),"100.64.1.1:"])
            self.assertIn("--conflict=rename",arguments("receive"))
            with self.assertRaises(ValueError):arguments("send","100.64.1.1",d)

    def test_mode(self):
        with TemporaryDirectory() as d,patch.dict('os.environ',XDG_CONFIG_HOME=d):
            self.assertEqual(appearance(),"")
            f=Path(d)/"denial/settings.json"
            f.parent.mkdir()
            f.write_text('{"appearance":{"glass":{"appearance":"light"}}}')
            self.assertEqual(appearance(),"light")
