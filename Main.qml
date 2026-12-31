import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
ApplicationWindow{
 id:w
 width:390;height:780;visible:true;title:"DenTail"
 flags:Qt.Window
 minimumWidth:300;minimumHeight:300
 font.family:"Noto Sans CJK SC"
 property bool dark:false
 readonly property color accent:dark?"#85d8cf":"#086f68"
 property color ink:dark?"#f4f3f8":"#201f28"
 property color dim:dark?"#b9b7c4":"#656270"
 property color bg:dark?"#15151a":"#f3f3f7"
 property color pane:dark?"#24242c":"#ffffff"
 property color line:dark?"#373740":"#e9e8ef"
 property color good:dark?"#68dfae":"#137451"
 property color bad:dark?"#ff9f9f":"#b73244"
 property color contrast:(accent.r*0.299+accent.g*0.587+accent.b*0.114)>0.57?"#17161c":"#ffffff"
 function mix(a,b,t){return Qt.rgba(a.r*(1-t)+b.r*t,a.g*(1-t)+b.g*t,a.b*(1-t)+b.b*t,1)}
 property color tint:mix(pane,accent,dark?0.17:0.13)
 color:bg
 property var s:({state:"Loading",me:{},peers:[],warnings:[]})
 property bool online:s.state==="Running"
 property bool logged:online||s.state==="Stopped"||s.state==="Starting"
 property bool busy:false
 property string auth:""
 property string task:""
 property string selfIp:s.me.ip||""
 property int tab:0
 property string sub:""
 property string tip:""
 property var focusPeer:({})
 property var person:s.peers.find(p=>p.id===focusPeer.id&&p.ip===focusPeer.ip)||({})
 property var accounts:[]
 property var chosen:({})
 property string pendingFile:""
 property var filtered:s.peers.filter(p=>[p.name,p.host,p.dns,p.ip,p.user,p.os].join(" ").toLowerCase().includes(search.text.trim().toLowerCase())&&(!onlyOnline||p.online))
 property bool onlyOnline:false
 property var titles:["网络","设备","传输","设置"]
 property var labels:({"Running":"已连接","Stopped":"已断开","NeedsLogin":"尚未登录","NeedsMachineAuth":"等待设备审批","Starting":"正在连接","Unavailable":"服务不可用","Loading":"正在读取","NoState":"服务启动中","InUseOtherUser":"其他用户正在使用"})
 function go(n){sub="";tab=n;scroll.contentY=0;search.focus=false;transition.restart()}
 function page(p){sub=p;scroll.contentY=0;transition.restart()}
 function flash(t){tip=t;timer.restart()}
 function run(a,v="",f=""){
   if(busy){flash("请等待当前操作结束");return}
   if(api.run(a,String(v),f)){task=a;busy=true}
 }
 function ask(title,desc,a,v="",f=""){chosen={title:title,body:desc,a:a,v:v,f:f};popup.open()}
 function info(title,desc){ask(title,desc,"")}
 function copy(t){api.copy(t);flash("已复制")}
 function deviceIcon(p){return ["android","ios"].includes((p.os||"").toLowerCase())?"smartphone":"monitor"}
 function toggleTunnel(){
   if(auth){api.browse(auth);return}
   if(busy){flash("正在等待授权…");return}
   if(online)run("down")
   else if(s.state==="Unavailable")api.refresh()
   else if(s.state==="NeedsMachineAuth")api.browse("https://login.tailscale.com/admin/machines")
   else run("up")
 }
 function peer(p){focusPeer=p;if(!dual)page("设备详情")}
 function chooseFile(p){focusPeer=p;picker.open()}
 Connections{
   target:api
   function onStatus(data){s=data;if(online&&task!=="login")auth=""}
   function onColors(n){dark=n}
   function onFinished(){busy=false;task="";auth=""}
   function onLink(u){auth=u;api.browse(u)}
   function onResult(t,m){if(t){auth="";info(t,m)}else flash(m)}
   function onProfiles(a){accounts=a;page("切换账号")}
 }
 FileDialog{id:picker;title:"选择要发送的文件";currentFolder:homeUrl;options:FileDialog.DontUseNativeDialog
   onAccepted:{let path=selectedFile.toString();ask("发送文件？",decodeURIComponent(path.split("/").pop())+"\n→ "+focusPeer.name+" · "+focusPeer.ip,"send",focusPeer.ip,path)}
 }
 Shortcut{sequence:"Escape";onActivated:if(sub)go(tab)}
 component T:Text{
   color:ink;font.pixelSize:15;textFormat:Text.PlainText;elide:Text.ElideRight;verticalAlignment:Text.AlignVCenter
 }
 component I:Image{
   property string name:""
   source:name?"icons/"+(dark?"dark-":"light-")+name+".png":""
   sourceSize:Qt.size(88,88);width:21;height:21;fillMode:Image.PreserveAspectFit
 }
 component B:AbstractButton{
   implicitWidth:44;implicitHeight:46
   scale:down?0.965:1;Behavior on scale{NumberAnimation{duration:100}}
   background:Rectangle{radius:18;color:parent.down?line:pane}
 }
 component Card:Rectangle{
   Layout.fillWidth:true;radius:24;color:pane;implicitHeight:inner.implicitHeight+12
   default property alias parts:inner.data
   ColumnLayout{id:inner;x:6;y:6;width:parent.width-12;spacing:0}
 }
 component Caption:T{
   Layout.fillWidth:true;Layout.leftMargin:9;Layout.topMargin:5;font.pixelSize:13;font.weight:600;color:dim
 }
 component Note:T{
   Layout.fillWidth:true;Layout.leftMargin:8;Layout.rightMargin:8;font.pixelSize:13;color:dim;wrapMode:Text.Wrap;lineHeight:1.14
 }
 component Entry:B{
   id:e
   property string sym:""
   property string label:""
   property string detail:""
   property string tail:"chevron-right"
   property string value:""
   property bool toggle:false
   property bool onState:false
   property bool danger:false
   property bool dot:false
   property bool live:false
   Layout.fillWidth:true;implicitHeight:detail?62:50;opacity:enabled?1:0.55;Accessible.name:label
   contentItem:RowLayout{spacing:11
     Item{Layout.leftMargin:8;Layout.preferredWidth:32;Layout.preferredHeight:34
       I{name:e.sym;anchors.centerIn:parent}
       Rectangle{visible:e.dot;anchors.right:parent.right;anchors.bottom:parent.bottom;width:12;height:12;radius:6;color:e.live?good:dim;border.color:pane;border.width:2}
     }
     ColumnLayout{Layout.fillWidth:true;spacing:2
       T{text:e.label;Layout.fillWidth:true;font.weight:550;color:e.danger?bad:ink}
       T{text:e.detail;visible:!!e.detail;Layout.fillWidth:true;font.pixelSize:12;color:dim}
     }
     T{visible:!!e.value;text:e.value;Layout.maximumWidth:e.width*0.38;color:dim;font.pixelSize:13}
     I{visible:!e.toggle&&!!e.tail;name:e.tail;Layout.preferredWidth:17;Layout.preferredHeight:17;Layout.rightMargin:11;opacity:0.65}
     Rectangle{visible:e.toggle;Layout.rightMargin:8;implicitWidth:45;implicitHeight:27;radius:14;color:e.onState?accent:mix(pane,dim,0.4)
       Rectangle{width:21;height:21;radius:11;y:3;x:e.onState?21:3;color:e.onState?contrast:"#ffffff";Behavior on x{NumberAnimation{duration:160;easing.type:Easing.OutCubic}}}
     }
   }
 }
 component PeerRow:Entry{
    required property var modelData
    sym:deviceIcon(modelData);label:modelData.name;detail:modelData.ip+"  ·  "+(modelData.online?"在线":"离线")
    dot:true;live:modelData.online;onClicked:peer(modelData)
 }
 component MainButton:B{
   property string label:""
   Layout.fillWidth:true;implicitHeight:51;opacity:enabled?1:0.65
   background:Rectangle{radius:26;color:accent}
   contentItem:T{text:parent.label;color:contrast;horizontalAlignment:Text.AlignHCenter;font.weight:700;font.pixelSize:16}
 }
 component Section:ColumnLayout{Layout.fillWidth:true;spacing:11}
 ColumnLayout{
   x:rail+Math.max(14,(w.width-rail-width)/2-(dual?sideWidth/2:0));y:wide?18:12
   property real sideWidth:dual?Math.min(460,(w.width-rail-64)*0.48)+16:0
   width:Math.min(dual?650:716,w.width-rail-sideWidth-(wide?48:28));height:w.height-(wide?34:34);spacing:10
   RowLayout{Layout.fillWidth:true;Layout.preferredHeight:49;spacing:9
     B{visible:!!sub;contentItem:Item{I{name:"arrow-left";anchors.centerIn:parent}} onClicked:go(tab);Accessible.name:"返回"}
     T{Layout.fillWidth:true;Layout.leftMargin:5;text:sub||titles[tab];font.pixelSize:sub?21:26;font.weight:750}
     B{visible:!sub;Accessible.name:"刷新";contentItem:Item{I{name:"refresh-cw";width:19;height:19;anchors.centerIn:parent}} onClicked:{api.refresh();flash("正在刷新")}}
   }
   Flickable{
     id:scroll;Layout.fillWidth:true;Layout.fillHeight:true;contentWidth:width;contentHeight:body.implicitHeight+12;clip:true;boundsBehavior:Flickable.StopAtBounds
     NumberAnimation{id:transition;target:body;property:"opacity";from:0.3;to:1;duration:180}
     ColumnLayout{
       id:body;width:parent.width;spacing:12
       Section{visible:tab===0&&!sub
         Rectangle{Layout.fillWidth:true;implicitHeight:Math.min(232,Math.max(188,w.height*0.36));radius:30;color:tint
           ColumnLayout{anchors.fill:parent;anchors.margins:18;spacing:4
             RowLayout{Layout.fillWidth:true
               T{text:"TAILSCALE";font.letterSpacing:2;font.pixelSize:12;font.weight:700;Layout.fillWidth:true}
               Rectangle{width:9;height:9;radius:5;color:online?good:dim}
             }
             Item{Layout.fillWidth:true;Layout.fillHeight:true
               Column{anchors.verticalCenter:parent.verticalCenter;width:parent.width-86;spacing:3
                 T{text:labels[s.state]||s.state;font.pixelSize:25;font.weight:750;width:parent.width;minimumPixelSize:16;fontSizeMode:Text.HorizontalFit}
                 T{text:online?s.network||s.me.ip:auth?"请在浏览器中完成授权":s.state==="NeedsLogin"?"登录后访问你的设备":s.me.name||"检查 tailscaled 服务";width:parent.width;font.pixelSize:13;color:dim;wrapMode:Text.Wrap;maximumLineCount:2}
               }
               Item{anchors.right:parent.right;anchors.verticalCenter:parent.verticalCenter;width:76;height:76
                 Repeater{model:9
                   Rectangle{required property int index;x:(index%3)*27;y:Math.floor(index/3)*27;width:20;height:20;radius:10
                     color:[1,3,4,5].includes(index)?ink:mix(tint,ink,0.18)
                     id:tileDot; Connections{target:w;function onBusyChanged(){if(!w.busy)tileDot.scale=1}}
                     SequentialAnimation on scale{running:busy;loops:Animation.Infinite;PauseAnimation{duration:index*50} NumberAnimation{to:0.65;duration:260} NumberAnimation{to:1;duration:260} PauseAnimation{duration:(8-index)*50}}
                   }
                 }
               }
             }
             MainButton{label:auth?"继续登录":busy?"正在处理…":online?"断开连接":s.state==="Unavailable"?"重试":s.state==="NeedsMachineAuth"?"管理设备审批":s.state==="NeedsLogin"?"登录 Tailscale":"连接"
               enabled:!!auth||(!busy&&["Running","Stopped","NeedsLogin","NeedsMachineAuth","Unavailable"].includes(s.state))
               background:Rectangle{radius:26;color:ink}
               contentItem:T{text:parent.label;color:bg;font.weight:700;horizontalAlignment:Text.AlignHCenter}
               onClicked:w.toggleTunnel()}
           }
         }
         Note{visible:!!auth;text:"登录链接仅供本人使用。轻触下方按钮复制后，在浏览器中打开。"}
         Card{visible:!!auth;Entry{label:"复制登录链接";sym:"link";tail:"copy";onClicked:copy(auth)}}
         Caption{text:"这台设备"}
         Card{
           Entry{label:s.me.name||"本机";detail:selfIp||"Linux · 暂无 Tailscale IP";sym:wide?"monitor":"smartphone";tail:selfIp?"copy":"info";onClicked:selfIp?copy(selfIp):info("这台设备","登录后，Tailscale 将为此设备分配专用 IP。")}
           Entry{sym:"globe";label:"出口节点";value:s.exitName||"未使用";onClicked:page("出口节点")}
         }
         Card{visible:logged
           Entry{label:"网络设备";sym:"network";value:s.peers.filter(p=>p.online).length+" / "+s.peers.length+" 在线";onClicked:go(1)}
         }
         Note{visible:!logged&&!auth;text:s.state==="Unavailable"?"请安装 Tailscale 并启动 tailscaled 服务。":"登录会打开 Tailscale 授权页面。系统可能需要你验证本机管理员身份。"}
         Note{visible:logged&&s.warnings.length>0;text:s.warnings.join("\n")}
       }
       Section{visible:tab===1&&!sub
         Rectangle{Layout.fillWidth:true;implicitHeight:50;radius:25;color:pane
           RowLayout{anchors.fill:parent;anchors.leftMargin:16;anchors.rightMargin:10;spacing:6
             I{name:"search";Layout.preferredWidth:20;Layout.preferredHeight:20}
             TextField{id:search;Layout.fillWidth:true;color:ink;placeholderTextColor:dim;placeholderText:"设备、用户或 IP 地址";background:Item{} font.pixelSize:15;selectByMouse:true}
             B{visible:search.text.length>0;onClicked:search.clear();contentItem:Item{I{name:"x";anchors.centerIn:parent}}}
           }
         }
         RowLayout{Caption{text:"设备 · "+filtered.length}
           B{implicitWidth:94;implicitHeight:39;background:Rectangle{radius:20;color:onlyOnline?tint:pane}
             contentItem:T{text:"仅在线";horizontalAlignment:Text.AlignHCenter;font.pixelSize:13} onClicked:onlyOnline=!onlyOnline}
         }
         Card{visible:filtered.length>0;Repeater{model:tab===1&&!sub?filtered:[];PeerRow{}}}
         Note{visible:filtered.length===0;text:logged?"没有匹配的设备":"登录后可搜索和查看网络中的设备。"}
       }
       Section{visible:tab===2&&!sub
         Caption{text:"Taildrop"}
         Card{
           Entry{label:"接收文件";detail:"保存到 Downloads/Taildrop";sym:"file-down";tail:"arrow-down-to-line";enabled:online&&!busy;onClicked:run("receive")}
           Entry{label:"打开接收目录";sym:"folder-open";onClicked:api.folder("downloads")}
         }
         Caption{text:"发送到"}
         Note{text:online?"选择自己的在线设备，然后挑选一个文件。接收端需支持 Taildrop。":"请先连接 Tailscale。"}
         Card{visible:online&&targets.count>0
           Repeater{id:targets;model:tab===2&&online?s.peers.filter(p=>p.online&&p.user&&p.user===s.me.user):[]
             Entry{required property var modelData;label:modelData.name;detail:modelData.ip;sym:deviceIcon(modelData);tail:"file-up";enabled:!busy;onClicked:chooseFile(modelData)}
           }
         }
         Note{visible:online&&!targets.count;text:"没有其他在线的个人设备。"}
       }
       Section{visible:tab===3&&!sub
         Caption{text:"账号"}
         Card{
           Entry{label:s.me.user||"尚未登录";detail:s.network||"";sym:"users";tail:logged?"chevron-right":"arrow-up-right";onClicked:logged?run("profiles"):w.toggleTunnel()}
           Entry{visible:logged;label:"添加账号";sym:"plus";onClicked:run("login")}
           Entry{visible:logged;label:"退出当前账号";sym:"log-out";danger:true;onClicked:ask("退出账号？","本设备将断开连接，之后需要重新登录。","logout")}
         }
         Caption{text:"网络偏好"}
         Card{
           Entry{sym:"globe";label:"出口节点";value:s.exitName||"未使用";onClicked:page("出口节点")}
           Repeater{model:[["network","使用 Tailscale DNS","dns"],["shield","允许传入连接","incoming"],["server","接受子网路由","routes"]]
             Entry{required property var modelData;sym:modelData[0];label:modelData[1];toggle:true;onState:!!s[modelData[2]];enabled:logged&&s.prefs&&!busy;onClicked:run(modelData[2],!onState)}
           }
         }
         Caption{text:"支持"}
         Card{
           Entry{sym:"activity";label:"网络诊断";detail:"检测 UDP、IPv6 与中继延迟";onClicked:run("netcheck")}
           Entry{sym:"arrow-up-right";label:"管理控制台";onClicked:api.browse("https://login.tailscale.com/admin/machines")}
           Entry{sym:"key-round";label:"权限与安全";onClicked:info("权限与安全","连接和设置由系统的 tailscaled 管理。需要时会弹出系统授权。\n\n文件传输仅使用当前用户权限。若系统拒绝访问，可由管理员选择是否执行 sudo tailscale set --operator=$USER。该操作会授予用户持久的 Tailscale 管理权限。")}
         }
         Note{text:"DenTail 1.0.1  ·  非官方客户端\nTailscale "+(s.version||"未检测到")}
       }
       Section{visible:sub==="出口节点"
         Note{text:"使用另一台设备访问互联网。请选择你信任的出口节点。"}
         Card{
           Entry{label:"不使用";sym:"globe";tail:!s.exitName?"check":"";enabled:logged&&!busy;onClicked:run("exit")}
           Repeater{id:exits;model:s.peers.filter(p=>p.exit)
             Entry{required property var modelData;label:modelData.name;detail:modelData.online?modelData.ip:"离线";tail:modelData.selected?"check":"";sym:deviceIcon(modelData);enabled:modelData.online&&!busy&&logged;onClicked:ask("使用出口节点？","互联网流量将通过 "+modelData.name+" 路由。","exit",modelData.ip)}
           }
         }
         Note{visible:!exits.count;text:logged?"此网络没有可用的出口节点。":"登录后可选择出口节点。"}
         Card{Entry{sym:"wifi";label:"允许访问本地网络";toggle:true;onState:!!s.lan;enabled:!!s.exitName&&s.prefs&&!busy;onClicked:run("lan",!s.lan)}}
       }
       Section{visible:sub==="切换账号"
         Card{Repeater{model:accounts
            Entry{required property var modelData;label:modelData.account||modelData.nickname;detail:modelData.tailnet||"";sym:"users";tail:modelData.selected?"check":"chevron-right";onClicked:if(!modelData.selected){ask("切换账号？",label,"switch",modelData.id);go(3)}}
         }}
         Entry{label:"添加账号";sym:"plus";onClicked:run("login")}
       }
       Details{visible:sub==="设备详情"&&!dual}
     }
   }
   Bottom{visible:!wide&&!sub}
 }
 component Details:Section{
    Caption{text:person.name||"设备详情"}
    Note{visible:!person.ip;text:"设备已离线或已移出网络。"}
    Card{
      Entry{sym:deviceIcon(person);label:person.host||person.name||"设备";detail:[person.os,person.online?"在线":"离线"].filter(Boolean).join(" · ");dot:true;live:!!person.online;tail:""}
      Entry{visible:!!person.user;sym:"users";label:person.user||"";tail:""}
      Repeater{model:person.ips||[]
        Entry{required property string modelData;sym:"network";label:modelData;tail:"copy";onClicked:copy(label)}
      }
      Entry{visible:!!person.dns;sym:"globe";label:person.dns||"";detail:"MagicDNS";tail:"copy";onClicked:copy(label)}
      Entry{visible:!!person.last&&!person.online&&!person.last.startsWith("0001");sym:"activity";label:"最后在线";detail:person.last?new Date(person.last).toLocaleString():"";tail:""}
    }
    Card{
      Entry{label:"Ping";sym:"activity";enabled:online&&!busy&&!!person.ip;onClicked:run("ping",person.ip)}
      Entry{label:"发送文件";sym:"file-up";visible:!!person.user&&person.user===s.me.user;enabled:online&&!!person.online&&!busy;onClicked:chooseFile(person)}
      Entry{label:"用作出口节点";sym:"globe";visible:!!person.exit;enabled:online&&!!person.online&&!busy;onClicked:ask("使用出口节点？","互联网流量将通过 "+person.name+" 路由。","exit",person.ip)}
    }
 }
 property bool wide:width>=660||height<455&&width>=530
 property bool dual:width>=980&&tab===1
 onDualChanged:if(dual&&sub==="设备详情")sub=""
 property int rail:wide?(width>=870?202:82):0
 property var symbols:["network","monitor","file-up","settings"]
 component Bottom:Rectangle{
   Layout.fillWidth:true;implicitHeight:65;radius:32;color:pane
   Rectangle{height:55;radius:28;y:5;width:(parent.width-10)/4;x:5+tab*width;color:tint;Behavior on x{NumberAnimation{duration:215;easing.type:Easing.OutCubic}}}
   RowLayout{anchors.fill:parent;anchors.margins:5;spacing:0
     Repeater{model:4
       B{required property int index;Layout.fillWidth:true;Layout.fillHeight:true
         background:Item{}
         contentItem:Column{spacing:2;topPadding:5
           I{name:symbols[index];anchors.horizontalCenter:parent.horizontalCenter}
           T{text:titles[index];anchors.horizontalCenter:parent.horizontalCenter;font.pixelSize:12;font.weight:tab===index?700:500}
         }
         onClicked:go(index)
       }
     }
   }
 }
 Rectangle{visible:wide;width:rail;height:parent.height;color:pane
   ColumnLayout{anchors.fill:parent;anchors.margins:10;spacing:7
     RowLayout{Layout.fillWidth:true;Layout.preferredHeight:60;Layout.leftMargin:13;spacing:10
       Image{source:"dentail.png";Layout.preferredWidth:36;Layout.preferredHeight:36}
       T{visible:rail>120;text:"DenTail";font.weight:750;font.pixelSize:20}
     }
     Repeater{model:4
       B{required property int index;Layout.fillWidth:true;implicitHeight:52;Accessible.name:titles[index]
         background:Rectangle{color:tab===index?tint:parent.hovered?line:pane;radius:17}
         Row{anchors.verticalCenter:parent.verticalCenter;leftPadding:rail>120?16:20;spacing:14
           I{name:symbols[index]}
           T{text:titles[index];visible:rail>120;font.weight:600}
         }
         onClicked:go(index)
       }
     }
     Item{Layout.fillHeight:true}
     T{visible:rail>120&&w.height>400;Layout.leftMargin:10;Layout.fillWidth:true;text:labels[s.state]||"";color:online?good:dim;font.pixelSize:13}
   }
 }
 Flickable{
   visible:dual;clip:true;width:Math.min(460,(w.width-rail-64)*0.48);x:w.width-width-24;y:78;height:Math.max(100,w.height-100)
   contentWidth:width;contentHeight:side.implicitHeight
   ColumnLayout{id:side;width:parent.width;spacing:12
     Details{visible:!!person.ip}
     Note{visible:!person.ip;text:"选择一台设备，查看地址和连接状态。"}
   }
 }
 Popup{
   id:popup;parent:Overlay.overlay;modal:true;focus:true;padding:20;width:Math.min(440,w.width-24)
   x:(w.width-width)/2;y:wide?(w.height-height)/2:Math.max(6,w.height-height-20)
   background:Rectangle{radius:26;color:pane;border.color:line}
   enter:Transition{NumberAnimation{property:"scale";from:0.96;to:1;duration:145;easing.type:Easing.OutCubic}}
   contentItem:ColumnLayout{spacing:14
     T{text:chosen.title||"";font.pixelSize:19;font.weight:700;Layout.fillWidth:true}
     Flickable{clip:true;Layout.fillWidth:true;Layout.preferredHeight:Math.min(w.height*0.48,desc.implicitHeight)
       contentHeight:desc.implicitHeight;contentWidth:width
       T{id:desc;width:parent.width;wrapMode:Text.WrapAnywhere;text:chosen.body||"";font.pixelSize:14;color:dim}
     }
     RowLayout{
       B{visible:!!chosen.a;Layout.fillWidth:true;contentItem:T{text:"取消";horizontalAlignment:Text.AlignHCenter} onClicked:popup.close()}
       MainButton{label:chosen.a?"确认":"知道了";onClicked:{popup.close();if(chosen.a)run(chosen.a,chosen.v,chosen.f)}}
     }
   }
 }
 Timer{id:timer;interval:2300}
 Rectangle{visible:timer.running||busy;anchors.horizontalCenter:parent.horizontalCenter;anchors.bottom:parent.bottom;anchors.bottomMargin:wide?22:101
   width:Math.min(w.width-24,msg.implicitWidth+36);height:44;radius:22;color:ink
   T{id:msg;anchors.centerIn:parent;text:timer.running?tip:auth?"等待浏览器授权…":task==="send"?"正在发送文件…":"正在处理…";color:bg;horizontalAlignment:Text.AlignHCenter}
 }
}
