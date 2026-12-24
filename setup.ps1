# AI Quick Start - Windows setup and chat
# ASCII-only source; compatible with Windows PowerShell 5.1.
# User-visible text is Simplified Chinese, stored as base64 UTF-8 and decoded
# at runtime so both -File and irm | iex work on Windows PowerShell 5.1.

function Initialize-AiqsConsoleEncoding {
    try {
        $utf8 = New-Object System.Text.UTF8Encoding -ArgumentList @($false)
        $global:OutputEncoding = $utf8
    } catch {
    }
    try {
        [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding -ArgumentList @($false)
    } catch {
    }
    try {
        [Console]::InputEncoding = New-Object System.Text.UTF8Encoding -ArgumentList @($false)
    } catch {
    }
}

Initialize-AiqsConsoleEncoding

function New-AiqsUiStrings {
    $encoded = @'
cmVkYWN0ZWQ9W+W3suiEseaVj10Kc3RhdGUucGVuZGluZz3nrYnlvoXkuK0Kc3RhdGUucnVubmlu
Zz3ov5vooYzkuK0Kc3RhdGUuZG9uZT3lt7LlrozmiJAKc3RhdGUuZmFpbGVkPeWksei0pQpzdGF0
ZS5za2lwcGVkPeW3sui3s+i/hwpzdGVwLmFkbWluPeeuoeeQhuWRmOadg+mZkApzdGVwLnRhaWxz
Y2FsZT3lronoo4UgVGFpbHNjYWxlCnN0ZXAuam9pbj3liqDlhaUgdGFpbG5ldApzdGVwLnNzaD3l
ronoo4XmiJblkK/liqggT3BlblNTSCBTZXJ2ZXIKc3RlcC5rZXk95re75YqgIE11c2UgU1NIIOWF
rOmSpQpzdGVwLnN1bW1hcnk96L+e5o6l5pGY6KaBCnN1bW1hcnkudGl0bGU9QUkgUXVpY2sgU3Rh
cnQgLSDov57mjqXmkZjopoEKc3VtbWFyeS50aXRsZV9kcnk9QUkgUXVpY2sgU3RhcnQgLSDov57m
jqXmkZjopoHvvIjor5Xov5DooYzvvIkKc3VtbWFyeS5ob3N0bmFtZT3kuLvmnLrlkI3vvJp7MH0K
c3VtbWFyeS51c2VyPeeUqOaIt++8mnswfQpzdW1tYXJ5LmlwX3VuYXZhaWxhYmxlPVRhaWxzY2Fs
ZSBJUHY077ya5LiN5Y+v55SoCnN1bW1hcnkuaXBfdW5jaGFuZ2VkPVRhaWxzY2FsZSBJUHY077ya
5pyq5pu05pS5CnN1bW1hcnkuc3NoZF91bmtub3duX3BhaXI9c3NoZO+8muacquefpSAvIOacquef
pQpzdW1tYXJ5LnNzaGRfdW5jaGFuZ2VkPXNzaGTvvJrmnKrmm7TmlLkKc3VtbWFyeS5tdXNlX3Vu
a25vd249TXVzZSDlhazpkqXvvJrmnKrnn6XvvIhhZG1pbmlzdHJhdG9yc19hdXRob3JpemVkX2tl
eXPvvIkKc3VtbWFyeS5tdXNlX3VuY2hhbmdlZD1NdXNlIOWFrOmSpe+8muacquabtOaUuQpzdW1t
YXJ5LnNzaF91bmF2YWlsYWJsZT1TU0jvvJrkuI3lj6/nlKgKc3VtbWFyeS5zc2hfbm90X2dlbmVy
YXRlZD1TU0jvvJror5Xov5DooYzkuK3kuI3nlJ/miJAKc3VtbWFyeS5zZXR1cF9lcnJvcj3liJ3l
p4vljJbplJnor6/vvJp7MH0Kc3VtbWFyeS5ub3RlPeazqOaEj++8mmFkbWluaXN0cmF0b3JzX2F1
dGhvcml6ZWRfa2V5cyDku4Xlr7nnrqHnkIblkZjnu4TotKbmiLfnlJ/mlYjjgIIKc3VtbWFyeS5q
b2luX21vZGU95Yqg5YWl5pa55byP77yI5pys5qyh6YCJ5oup77yJ77yaezB9CnN0YXR1cy51bmtu
b3duPeacquefpQpzdGF0dXMudXNlcl9mYWxsYmFjaz3nlKjmiLcKc3RhdHVzLm5vdF9pbnN0YWxs
ZWQ95pyq5a6J6KOFCnN0YXR1cy5ydW5uaW5nPei/kOihjOS4rQpzdGF0dXMuc3RvcHBlZD3lt7Ll
gZzmraIKc3RhdHVzLnN0YXJ0X3BlbmRpbmc95q2j5Zyo5ZCv5YqoCnN0YXR1cy5zdG9wX3BlbmRp
bmc95q2j5Zyo5YGc5q2iCnN0YXR1cy5wYXVzZWQ95bey5pqC5YGcCnN0YXR1cy5hdXRvbWF0aWM9
6Ieq5YqoCnN0YXR1cy5tYW51YWw95omL5YqoCnN0YXR1cy5kaXNhYmxlZD3lt7LnpoHnlKgKc3Rh
dHVzLnVuYXZhaWxhYmxlPeS4jeWPr+eUqApzdGF0dXMuc3NoX3VuYXZhaWxhYmxlX25vdF9jb25u
ZWN0ZWQ95LiN5Y+v55So77yIVGFpbHNjYWxlIOacqui/nuaOpe+8iQpzdGF0dXMua2V5X21pc3Np
bmc957y65aSx77yIYWRtaW5pc3RyYXRvcnNfYXV0aG9yaXplZF9rZXlz77yJCnN0YXR1cy5rZXlf
cHJlc2VudD3lrZjlnKjvvIhhZG1pbmlzdHJhdG9yc19hdXRob3JpemVkX2tleXPvvIkKc3RhdHVz
LnVuY2hhbmdlZD3mnKrmm7TmlLkKZXhpdF9jb2RlPemAgOWHuueggSB7MH0Kd29ya2VyLnVuZXhw
ZWN0ZWRfZW5kPeWIneWni+WMluWQjuWPsOW3peS9nOe6v+eoi+aEj+Wklue7k+adn+OAggphcmNo
LnVuc3VwcG9ydGVkPeS4jeaUr+aMgeeahOWkhOeQhuWZqOaetuaehO+8mnswfQp0YWlsc2NhbGUu
dmVyc2lvbl90aW1lb3V0PeeJiOacrOajgOafpei2heaXtgp0YWlsc2NhbGUudmVyc2lvbl9lbXB0
eT3niYjmnKzovpPlh7rkuLrnqboKZG93bmxvYWQuc3RhcnQ95q2j5Zyo5LiL6L29IFRhaWxzY2Fs
ZSBNU0nvvIjnrKwgezB9IOasoe+8jOWFsSAzIOasoe+8iS4uLgpkb3dubG9hZC5wcm9ncmVzc19w
ZXJjZW50Peato+WcqOS4i+i9vSBUYWlsc2NhbGUgTVNJ77yaezB9IE1C77yIezF9Je+8iQpkb3du
bG9hZC5wcm9ncmVzcz3mraPlnKjkuIvovb0gVGFpbHNjYWxlIE1TSe+8mnswfSBNQgpkb3dubG9h
ZC5lbXB0eT3kuIvovb3nmoTmlofku7bkuLrnqbrjgIIKZG93bmxvYWQuc2l6ZV9taXNtYXRjaD3k
uIvovb3nmoQgTVNJIOWkp+Wwj+S4jiBDb250ZW50LUxlbmd0aCDkuI3kuIDoh7TjgIIKZG93bmxv
YWQuZmFpbGVkPVRhaWxzY2FsZSBNU0kg5LiL6L295ZyoIDMg5qyh5bCd6K+V5ZCO5aSx6LSl77ya
ezB9CmRvd25sb2FkLnJldHJ5PeesrCB7MH0g5qyh5LiL6L295aSx6LSl77yM5q2j5Zyo6YeN6K+V
Li4uCnRhaWxzY2FsZS5jaGVja2luZ19leGlzdGluZz3mraPlnKjmo4Dmn6Xlt7Llronoo4XnmoQg
VGFpbHNjYWxlLi4uCnRhaWxzY2FsZS52ZXJzaW9uX2ZhaWxlZF9wcmVzZW50PVRhaWxzY2FsZSDl
t7LlrZjlnKjvvIzkvYbniYjmnKzmo4Dmn6XlpLHotKXvvJp7MH0KdGFpbHNjYWxlLmluc3RhbGxp
bmc95q2j5Zyo6Z2Z6buY5a6J6KOFIFRhaWxzY2FsZS4uLgp0YWlsc2NhbGUuaW5zdGFsbGVyX3Rp
bWVvdXQ9VGFpbHNjYWxlIOWuieijheeoi+W6j+i2heaXtuOAggp0YWlsc2NhbGUuaW5zdGFsbGVy
X2ZhaWxlZD1UYWlsc2NhbGUg5a6J6KOF5aSx6LSl77yaezB9CnRhaWxzY2FsZS5pbnN0YWxsZWRf
cmVib290X3dhaXQ9VGFpbHNjYWxlIOW3suWuieijhe+8iOmcgOimgemHjeWQr++8ie+8m+ato+Wc
qOetieW+heWPr+aJp+ihjOaWh+S7ti4uLgp0YWlsc2NhbGUud2FpdGluZ19yZWFkeT3mraPlnKjn
rYnlvoUgVGFpbHNjYWxlIOWwsee7qi4uLgp0YWlsc2NhbGUucmVib290X25vdF9yZWFkeT1UYWls
c2NhbGUg5a6J6KOF6K+35rGC6YeN5ZCv77yM5LiU5ZyoIDYwIOenkuWGheacquWujOWFqOWwsee7
quOAgnswfQp0YWlsc2NhbGUubm90X3JlYWR5PVRhaWxzY2FsZSDlt7Llronoo4XvvIzkvYblnKgg
NjAg56eS5YaF5pyq5bCx57uq44CCezB9CnRhaWxzY2FsZS5zdGF0dXNfbm9fZGF0YT1zdGF0dXMg
5ZG95Luk5pyq6L+U5Zue5pWw5o2uCnRhaWxzY2FsZS5zdGF0dXNfaW52YWxpZF9qc29uPXN0YXR1
cyBKU09OIOaXoOaViO+8mnswfQpqb2luLm1vZGUubG9uZz3plb/mnJ/liqDlhaUKam9pbi5tb2Rl
LnRlbXA95Li05pe25Yqg5YWlCmpvaW4ubWVudS50aXRsZT3or7fpgInmi6nliqDlhaUgVGFpbHNj
YWxlIOeahOaWueW8j++8mgpqb2luLm1lbnUub3B0aW9uMT0gIDEuIOmVv+acn+WKoOWFpe+8iOiu
vuWkh+mVv+acn+S/neeVmeWcqOe9kee7nOS4re+8iVvpu5jorqRdCmpvaW4ubWVudS5vcHRpb24y
PSAgMi4g5Li05pe25Yqg5YWl77yI6K6+5aSH56a757q/5ZCO6Ieq5Yqo6YCA5Ye6572R57uc77yJ
CmpvaW4ubWVudS5wcm9tcHQ96K+36L6T5YWlIDEg5oiWIDLvvIznm7TmjqXlm57ovabpgInmi6np
lb/mnJ/liqDlhaXvvJoKam9pbi5tb2RlLmVudl9pbnZhbGlkPUFJUVNfSk9JTl9NT0RFIOeahOWA
vOaXoOaViO+8jOWwhuW/veeVpe+8m+acieaViOWAvOS4uiBsb25nIOaIliB0ZW1w44CCCmpvaW4u
bW9kZS5lbnZfcmVhc29uPeW3sumAmui/hyBBSVFTX0pPSU5fTU9ERSDmjIflrprliqDlhaXmlrnl
vI/jgIIKam9pbi5tb2RlLmNhbm9uaWNhbD1UYWlsc2NhbGUg5Yqg5YWl5pa55byP77yaezB944CC
CmpvaW4ubW9kZS5ub25pbnRlcmFjdGl2ZV9kZWZhdWx0Peacquiuvue9riBBSVFTX0pPSU5fTU9E
Re+8jOmdnuS6pOS6kuaooeW8j+m7mOiupOmVv+acn+WKoOWFpeOAggpqb2luLm1vZGUuZHJ5cnVu
X3JlZGlyZWN0ZWRfZGVmYXVsdD3or5Xov5DooYzvvJrmoIflh4bovpPlhaXlt7Lph43lrprlkJHk
uJTmnKrorr7nva4gQUlRU19KT0lOX01PREXvvIzpu5jorqTplb/mnJ/liqDlhaXjgIIKam9pbi5t
b2RlLmRyeXJ1bl9kZWZhdWx0Peivlei/kOihjO+8muacquiuvue9riBBSVFTX0pPSU5fTU9ERe+8
jOm7mOiupOmVv+acn+WKoOWFpeOAggpqb2luLm1vZGUuZHJ5cnVuX2hvb2tfcmVhc29uPeivlei/
kOihjO+8muW3suagueaNrui+k+WFpeaWh+S7tumAieaLqeWKoOWFpeaWueW8j+OAggpqb2luLm1v
ZGUuc2VsZWN0ZWQ95bey6YCJ5oupIFRhaWxzY2FsZSDliqDlhaXmlrnlvI/vvJp7MH3jgIIKam9p
bi5tb2RlLmludmFsaWRfaW5wdXQ96L6T5YWl5peg5pWI77yM6K+36L6T5YWlIDEg5oiWIDLvvIjn
m7TmjqXlm57ovabpgInmi6nplb/mnJ/liqDlhaXvvInjgIIKam9pbi5tb2RlLnRvb19tYW55X2lu
dmFsaWQ96L+e57ut6L6T5YWl5peg5pWI77yM5bey6buY6K6k6YCJ5oup6ZW/5pyf5Yqg5YWl44CC
CmpvaW4ubW9kZS5lb2ZfZGVmYXVsdD3mnKror7vlj5bliLDovpPlhaXvvIzpu5jorqTpgInmi6np
lb/mnJ/liqDlhaXjgIIKam9pbi5tb2RlLmhvb2tfbWlzc2luZz3mj5DnpLrvvJrml6Dms5Xor7vl
j5YgQUlRU19DSEFUX0lOUFVUX0ZJTEXvvIzmlLnnlKjmoIflh4bovpPlhaXjgIIKam9pbi5jaGVj
a2luZz3mraPlnKjmo4Dmn6XlvZPliY0gdGFpbG5ldCDov57mjqUuLi4Kam9pbi5hbHJlYWR5X2Nv
bm5lY3RlZD3lt7Lov57mjqXvvIzkv53nlZnnjrDmnInov57mjqXvvIjnjrDmnInov57mjqXnmoTl
rp7pmYXliqDlhaXmlrnlvI/mnKrnn6XvvInvvJp7MH0Kam9pbi5ob3N0X3N1ZmZpeD3vvIh7MH3v
vIkKam9pbi51bmF0dGVuZGVkX3N1ZmZpeD3vvJvlt7LlkK/nlKggdW5hdHRlbmRlZApqb2luLm1p
c3Npbmdfa2V5X3RlbXA957y65bCRIEFJUVNfVFNfQVVUSEtFWV9URU1Q77yM5peg5rOV5Lul5Li0
5pe25Yqg5YWl5pa55byP6L+e5o6lIHRhaWxuZXTjgIIKam9pbi5taXNzaW5nX2tleV9sb25nPee8
uuWwkSBBSVFTX1RTX0FVVEhLRVlfTE9OR++8iOaIluWFvOWuueeahCBBSVFTX1RTX0FVVEhLRVnv
vInvvIzml6Dms5Xku6Xplb/mnJ/liqDlhaXmlrnlvI/ov57mjqUgdGFpbG5ldOOAggpqb2luLmlu
dmFsaWRfa2V5X3RlbXA9QUlRU19UU19BVVRIS0VZX1RFTVAg5YyF5ZCr5LiN5pSv5oyB55qE56m6
5qC844CB5byV5Y+35oiW5o6n5Yi25a2X56ym44CCCmpvaW4uaW52YWxpZF9rZXlfbG9uZz1BSVFT
X1RTX0FVVEhLRVlfTE9OR++8iOaIliBBSVFTX1RTX0FVVEhLRVnvvInljIXlkKvkuI3mlK/mjIHn
moTnqbrmoLzjgIHlvJXlj7fmiJbmjqfliLblrZfnrKbjgIIKam9pbi5qb2luaW5nPeato+WcqOS7
pXswfeaWueW8j+WKoOWFpSB0YWlsbmV077yI5Li75py65ZCN77yaezF977yJLi4uCmpvaW4uam9p
bmVkPeW3suWKoOWFpSB0YWlsbmV077yIezB977yJ77yaezF9CmpvaW4uZmFpbGVkPeWKoOWFpSB0
YWlsbmV0IOWksei0pe+8iOmAgOWHuueggSB7MH3vvIkKam9pbi5mYWlsZWRfc3RhdGU977yb54q2
5oCBPXswfQpqb2luLmZhaWxlZF9lcnJvcj3vvJt7MH0Kam9pbi50aW1lb3V0PeetieW+hSBUYWls
c2NhbGUg5Yqg5YWl6LaF5pe277yI5pyA5ZCO54q25oCB77yaezB977yJCm9wZW5zc2guZmlyZXdh
bGxfY3JlYXRlX2ZhaWxlZD3liJvlu7ogT3BlblNTSCDpmLLngavlopnop4TliJnlpLHotKXvvJp7
MH0Kb3BlbnNzaC5maXJld2FsbF91cGRhdGVfZmFpbGVkPeabtOaWsCBPcGVuU1NIIOmYsueBq+Wi
meinhOWImeWksei0pe+8mnswfQpvcGVuc3NoLmZpcmV3YWxsX21pc3NpbmdfYWZ0ZXI96YWN572u
5ZCO5pyq5om+5YiwIE9wZW5TU0gg6Ziy54Gr5aKZ6KeE5YiZ44CCCm9wZW5zc2guZmlyZXdhbGxf
bm90X2VuYWJsZWQ9T3BlblNTSCDpmLLngavlopnop4TliJnmnKrlkK/nlKjjgIHpnZ7lhaXnq5nm
iJbmnKrlhYHorrjjgIIKb3BlbnNzaC5maXJld2FsbF9wb3J0X2ZpbHRlcl9taXNzaW5nPee8uuWw
kSBPcGVuU1NIIOmYsueBq+Wimeerr+WPo+etm+mAieWZqOOAggpvcGVuc3NoLmZpcmV3YWxsX25v
dF90Y3AyMj1PcGVuU1NIIOmYsueBq+WimeinhOWImeacquWFgeiuuOWFpeermSBUQ1AgMjLjgIIK
b3BlbnNzaC5pbnN0YWxsaW5nX2NhcGFiaWxpdHk95q2j5Zyo5a6J6KOFIE9wZW5TU0ggU2VydmVy
IOWKn+iDve+8iOWPr+iDvemcgOimgeWHoOWIhumSn++8iS4uLgpvcGVuc3NoLmNhcGFiaWxpdHlf
ZmFpbGVkX2Rpc209QWRkLVdpbmRvd3NDYXBhYmlsaXR5IOWksei0pe+8jOato+WcqOWwneivlSBE
SVNNIOWbnumAgC4uLgpvcGVuc3NoLmRpc21fdGltZW91dD1PcGVuU1NIIERJU00g5Zue6YCA6LaF
5pe244CCQWRkLVdpbmRvd3NDYXBhYmlsaXR5IOmUmeivr++8mnswfQpvcGVuc3NoLmluc3RhbGxf
ZmFpbGVkPU9wZW5TU0gg5a6J6KOF5aSx6LSl44CCQWRkLVdpbmRvd3NDYXBhYmlsaXR577yaezB9
77ybRElTTSDpgIDlh7rnoIEgezF977yaezJ9Cm9wZW5zc2gucmVib290X3JlcXVpcmVkX3NlcnZp
Y2U9T3BlblNTSCBTZXJ2ZXIg5bey5a6J6KOF77yM5L2G6ZyA6KaB6YeN5ZCv5ZCOIHNzaGQg5pyN
5Yqh5omN5Y+v55So44CCCm9wZW5zc2guc2VydmljZV9taXNzaW5nX2FmdGVyX2NhcD1PcGVuU1NI
IFNlcnZlciDlip/og73lronoo4XlrozmiJDvvIzkvYbmnKrmib7liLAgc3NoZCDmnI3liqHjgIIK
b3BlbnNzaC5jb25maWd1cmluZ19zZXJ2aWNlPeato+WcqOmFjee9riBzc2hkIOacjeWKoS4uLgpv
cGVuc3NoLnNldF9zdGFydHVwX2ZhaWxlZD3orr7nva4gc3NoZCDlkK/liqjnsbvlnovlpLHotKXv
vJp7MH0Kb3BlbnNzaC5zdGFydGluZ19zZXJ2aWNlPeato+WcqOWQr+WKqCBzc2hkLi4uCm9wZW5z
c2guc3RhcnRfZmFpbGVkPeWQr+WKqCBzc2hkIOWksei0pe+8mnswfQpvcGVuc3NoLnNlcnZpY2Vf
bm90X3J1bm5pbmc9c3NoZCDmnKrov5vlhaUgUnVubmluZyDnirbmgIHjgIIKb3BlbnNzaC5zdGFy
dHVwX21vZGVfaW52YWxpZD1zc2hkIOWQr+WKqOexu+Wei+S4uuKAnHswfeKAne+8jOW6lOS4uiBB
dXRvbWF0aWPjgIIKb3BlbnNzaC5jb25maWd1cmluZ19maXJld2FsbD3mraPlnKjphY3nva4gT3Bl
blNTSCDpmLLngavlopnop4TliJkuLi4Kb3BlbnNzaC52ZXJpZnlpbmdfbGlzdGVuZXI95q2j5Zyo
6aqM6K+BIFRDUCAyMiDnm5HlkKwuLi4Kb3BlbnNzaC5ub3RfbGlzdGVuaW5nPXNzaGQg5q2j5Zyo
6L+Q6KGM77yM5L2GIFRDUCAyMiDmnKrnm5HlkKzjgIIKb3BlbnNzaC5kZXRhaWxfb2s9c3NoZCDl
t7Lov5DooYwv6Ieq5Yqo5ZCv5Yqo77ybVENQIDIyIOato+WcqOebkeWQrO+8m+mYsueBq+WimeW3
suWQr+eUqApvcGVuc3NoLmRldGFpbF9yZWJvb3Q977yI5bey6K+35rGC6YeN5ZCv77yJCmtleS53
cml0ZV9mYWlsZWQ95YaZ5YWlIGFkbWluaXN0cmF0b3JzX2F1dGhvcml6ZWRfa2V5cyDlpLHotKXv
vJp7MH0Ka2V5LmljYWNsc190aW1lb3V0PWljYWNscyDotoXml7bjgIIKa2V5LmljYWNsc19mYWls
ZWQ9aWNhY2xzIOWksei0pe+8jOmAgOWHuueggSB7MH3vvJp7MX0Ka2V5LmFjbF9maXhfZmFpbGVk
PeS/ruWkjSBhZG1pbmlzdHJhdG9yc19hdXRob3JpemVkX2tleXMgQUNMIOWksei0pe+8mnswfQpr
ZXkuYWNsX2luaGVyaXRhbmNlPUFDTCDnu6fmib/ku43lpITkuo7lkK/nlKjnirbmgIHjgIIKa2V5
LmFjbF9yZW1vdmVfZmFpbGVkPWljYWNscyDml6Dms5Xnp7vpmaTpop3lpJborr/pl67mnYPpmZDv
vJp7MH3jgIIKa2V5LmFjbF91bmV4cGVjdGVkX3ByaW5jaXBhbD1BQ0wg5LuN5ZCR5oSP5aSW55qE
5Li75L2T5o6I5LqI5LqG6K6/6Zeu5p2D6ZmQ44CCCmtleS5hY2xfbWlzc2luZ19mdWxsY29udHJv
bD1BQ0wg5pyq5ZCRIFNZU1RFTSDlkowgQWRtaW5pc3RyYXRvcnMg5o6I5LqIIEZ1bGxDb250cm9s
44CCCmtleS5hY2xfdmVyaWZ5X2ZhaWxlZD3pqozor4EgYWRtaW5pc3RyYXRvcnNfYXV0aG9yaXpl
ZF9rZXlzIEFDTCDlpLHotKXvvJp7MH0Ka2V5Lm5vdF9wcmVzZW50X2FmdGVyX3dyaXRlPeWGmeWF
peWQjuacquWPkeeOsCBNdXNlIOWFrOmSpeOAggprZXkuYWxyZWFkeV9wcmVzZW50PeW3suWtmOWc
qO+8mk11c2Ug5YWs6ZKl77ybQUNMIOW3sumZkOWItu+8iOS7heeuoeeQhuWRmOi0puaIt++8iQpr
ZXkuYWRkZWQ9TXVzZSDlhazpkqXlt7Lmt7vliqDvvJtBQ0wg5bey6ZmQ5Yi277yI5LuF566h55CG
5ZGY6LSm5oi377yJCmRyeXJ1bi5hcmNoaXRlY3R1cmVfZmFsbGJhY2s95Y+X5pSv5oyB55qE5p62
5p6ECmRyeXJ1bi5hZG1pbj3or5Xov5DooYzvvJrlsIbpqozor4HnrqHnkIblkZjmnYPpmZAKZHJ5
cnVuLnRhaWxzY2FsZT3or5Xov5DooYzvvJrlsIbkvb/nlKjnjrDmnIkgVGFpbHNjYWxl77yM5oiW
5a6J6KOFIHswfSBNU0kKZHJ5cnVuLmpvaW496K+V6L+Q6KGM77ya6Iul5bey6L+e5o6l5YiZ6Lez
6L+H77yM5ZCm5YiZ5LulezB95pa55byP5Yqg5YWlIHRhaWxuZXQKZHJ5cnVuLm9wZW5zc2g96K+V
6L+Q6KGM77ya5bCG5a6J6KOF5oiW5ZCv5YqoIE9wZW5TU0ggU2VydmVy77yM5bm25YWB6K645YWl
56uZIFRDUCAyMgpkcnlydW4ua2V5Peivlei/kOihjO+8muWwhuehruS/nSBNdXNlIOWFrOmSpeWt
mOWcqOS6jiBhZG1pbmlzdHJhdG9yc19hdXRob3JpemVkX2tleXPvvIzlubbpmZDliLYgQUNMCmRy
eXJ1bi5jb21wbGV0ZV9zdGVwPeivlei/kOihjOWujOaIkO+8m+acquWBmuS7u+S9leabtOaUuQpy
dW4uYWRtaW5fb2s95q2j5Zyo5Lul566h55CG5ZGY6Lqr5Lu96L+Q6KGMCnJ1bi5hZG1pbl9yZXF1
aXJlZD3pnIDopoHnrqHnkIblkZjmnYPpmZDmiY3og73lronoo4UgVGFpbHNjYWxlIOWSjCBPcGVu
U1NIIFNlcnZlcgpydW4uc2tpcHBlZF9hZG1pbj3lt7Lot7Pov4fvvJrpnIDopoHnrqHnkIblkZjm
nYPpmZAKcnVuLmNvbGxlY3Rpbmdfc3VtbWFyeT3mraPlnKjmlLbpm4bov57mjqXmkZjopoEuLi4K
cnVuLnN1bW1hcnlfcmVhZHlfZmFpbGVkPei/nuaOpeaRmOimgeW3suWwsee7qu+8m+WIneWni+WM
luWksei0pQpydW4uYWRtaW5fcmVxdWlyZWRfZXJyb3I96ZyA6KaB566h55CG5ZGY5p2D6ZmQ44CC
CnJ1bi5jaGVja2luZ190YWlsc2NhbGU95q2j5Zyo5qOA5p+lIFRhaWxzY2FsZS4uLgpydW4uYWxy
ZWFkeV9pbnN0YWxsZWQ95bey5a6J6KOF77yaezB9CnJ1bi5pbnN0YWxsZWQ95bey5a6J6KOF77ya
ezB9CnJ1bi5pbnN0YWxsZWRfcmVib290PeW3suWuieijhe+8mnswfe+8iOmcgOimgemHjeWQr++8
iQpydW4uY2hlY2tpbmdfdGFpbG5ldD3mraPlnKjmo4Dmn6UgdGFpbG5ldCDov57mjqUuLi4KcnVu
LmNhbm5vdF9qb2luX25vX3RhaWxzY2FsZT3ml6Dms5XliqDlhaUgdGFpbG5ldO+8mlRhaWxzY2Fs
ZSDmnKrlronoo4XjgIIKcnVuLmNoZWNraW5nX29wZW5zc2g95q2j5Zyo5qOA5p+lIE9wZW5TU0gg
U2VydmVyLi4uCnJ1bi5lbnN1cmluZ19rZXk95q2j5Zyo56Gu5L+dIE11c2Ug5YWs6ZKlLi4uCnJ1
bi5zdW1tYXJ5X3JlYWR5Pei/nuaOpeaRmOimgeW3suWwsee7qgpydW4uc3VtbWFyeV9yZWFkeV9m
YWlsdXJlcz3ov57mjqXmkZjopoHlt7LlsLHnu6rvvJvliJ3lp4vljJblrozmiJDkvYblrZjlnKjl
pLHotKXpobkKcnVuLnN1bW1hcnlfcmVhZHlfdW5leHBlY3RlZD3ov57mjqXmkZjopoHlt7LlsLHn
u6rvvJvliJ3lp4vljJbmhI/lpJblpLHotKUKcGFuZWwucHJvZ3Jlc3M95Yid5aeL5YyW6L+b5bqm
CnBhbmVsLnRpdGxlPSBBSSBRdWljayBTdGFydCB8IOS7heiBiuWkqSB8IC9oZWxwIC9zdGVwcyAv
ZXhpdApwYW5lbC50aXRsZV9wcm9ncmVzcz0g5Yid5aeL5YyW6L+b5bqmCnBhbmVsLnN1bW1hcnk9
5pGY6KaBCnBhbmVsLnNzaF91bmF2YWlsYWJsZT1TU0gg5LiN5Y+v55SoCnBhbmVsLmhvc3Q95Li7
5py677yaezB9CnBhbmVsLnNzaGQ9c3NoZO+8mnswfS97MX0KcGFuZWwua2V5X3ByZXNlbnQ95YWs
6ZKl77ya5a2Y5Zyo77yI566h55CG5ZGY6LSm5oi377yJCnBhbmVsLmtleV9taXNzaW5nPeWFrOmS
pe+8mue8uuWkse+8iOeuoeeQhuWRmOi0puaIt++8iQpwYW5lbC5zdW1tYXJ5X2pvaW495Yqg5YWl
5pa55byP77yaezB9CmNoYXQueW91X3ByZWZpeD3kvaA6IApjaGF0LmFpX3ByZWZpeD1BSTogCmNo
YXQuc3VtbWFyeV91bmF2YWlsYWJsZT3ov57mjqXmkZjopoHkuI3lj6/nlKjjgIIKY2hhdC51c2Vy
X2VjaG895L2gOiB7MH0KaGVscC5oZWFkZXI95ZG95Luk77yaCmhlbHAuaGVscD0gIC9oZWxwICAg
5pi+56S65q2k5biu5YqpCmhlbHAuY2xlYXI9ICAvY2xlYXIgIOa4heepuuiBiuWkqeiusOW9lQpo
ZWxwLnN0ZXBzPSAgL3N0ZXBzICDmmL7npLrlvZPliY3liJ3lp4vljJbmraXpqqTkuI7mkZjopoEK
aGVscC5leGl0PSAgL2V4aXQgICDpgIDlh7rogYrlpKkKaGVscC5xdWl0PSAgL3F1aXQgICDpgIDl
h7rogYrlpKkKaGVscC5mb290ZXI96IGK5aSp5LiN6IO95omn6KGM5pys5Zyw5ZG95Luk77yb5Yid
5aeL5YyW5Zyo5ZCO5Y+w54us56uL6L+Q6KGM44CCCnN0ZXBzLmhlYWRlcj3liJ3lp4vljJbmraXp
qqTvvJoKcHJvbXB0LnJvbGU95L2g5pivIEFJIFF1aWNrIFN0YXJ0IOeahOiBiuWkqeWKqeaJi+OA
ggpwcm9tcHQuY2hhdF9vbmx5PeS9oOS7heaPkOS+m+iBiuWkqeOAguS9oOS4jeiDveaJp+ihjOWR
veS7pOOAgeajgOafpeaWh+S7tuaIluiuoeeul+acuu+8jOS5n+S4jeiDveabtOaUueWIneWni+WM
lueKtuaAgeOAggpwcm9tcHQudXNlX3NuYXBzaG90PeWbnuetlOWIneWni+WMlui/m+W6pumXrumi
mOaXtu+8jOWPquiDveS9v+eUqOS4i+aWueaPkOS+m+eahOWIneWni+WMluW/q+eFp+OAguiLpeaf
kOmhueWAvOS4jeWPr+eUqO+8jOivt+aYjuehruivtOaYjuOAggpwcm9tcHQuc25hcHNob3Q95b2T
5YmN5Yid5aeL5YyW5b+r54Wn77yaCnByb21wdC5ub19vdXRzaWRlPeS4jeimgeWjsOensOS9oOaJ
p+ihjOS6huaTjeS9nOaIluiuv+mXruS6huacrOasoeWvueivneS5i+WklueahOS7u+S9leWGheWu
ueOAggpwcm9tcHQubGFuZ3VhZ2U96K+35aeL57uI5L2/55So566A5L2T5Lit5paH5Zue5aSN77yM
6Zmk6Z2e55So5oi35piO56Gu6KaB5rGC5L2/55So5YW25LuW6K+t6KiA44CCCnByb21wdC5qb2lu
X21vZGU9VGFpbHNjYWxlIOWKoOWFpeaWueW8j++8mnswfQpjaGF0LmVycm9yX25vX2tleT3ogYrl
pKnplJnor6/vvJrmnKrorr7nva4gQUlRU19BUElfS0VZ44CC5Yid5aeL5YyW5Y+v5Lul57un57ut
77yM5L2G5peg5rOV5Y+R6YCB6IGK5aSp6K+35rGC44CCCmNoYXQuZXJyb3JfaGVhZGVyc190aW1l
b3V0PeetieW+heiBiuWkqeWTjeW6lOWktOi2heaXtuOAggpjaGF0LmVycm9yX2ludmFsaWRfanNv
bj3ogYrlpKnlk43lupTkuI3mmK/mnInmlYjnmoQgSlNPTu+8mnswfQpjaGF0LmVycm9yX25vX2Nv
bnRlbnQ95pyN5Yqh5Zmo5pyq6L+U5Zue5YaF5a6544CCCmNoYXQuZXJyb3Jfc3RyZWFtX3RpbWVv
dXQ9562J5b6F5LiL5LiA5p2h5rWB5byP5ZON5bqU6LaF5pe244CCCmNoYXQuZXJyb3JfbW9kZWxf
bm9fY29udGVudD3mqKHlnovmnKrov5Tlm57lhoXlrrnjgIIKY2hhdC5lcnJvcl9wcmVmaXg96IGK
5aSp6ZSZ6K+v77yaezB9CmNoYXQuY2xlYXJlZD3ogYrlpKnorrDlvZXlt7LmuIXnqbrjgIIKY2hh
dC51bmtub3duX2NvbW1hbmQ95pyq55+l5ZG95Luk77yaezB944CC6L6T5YWlIC9oZWxwIOafpeec
i+WPr+eUqOWRveS7pOOAggpjaGF0LmxpbmVhcl9pbnRybzE9QUkgUXVpY2sgU3RhcnQg6IGK5aSp
77yI57q/5oCn5qih5byP77yJ44CC5Yid5aeL5YyW5bCG5Zyo5ZCO5Y+w6L+Q6KGM77yI5aaC5Y+v
55So77yJ44CCCmNoYXQubGluZWFyX2ludHJvMj3ogYrlpKnkuI3og73miafooYzmnKzlnLDlkb3k
u6TjgILovpPlhaUgL2hlbHAg5p+l55yL5ZG95Luk44CCCmNoYXQucHJvbXB0X3lvdT3kvaAKY2hh
dC5yZWFkeTE9QUkgUXVpY2sgU3RhcnQg6IGK5aSp5bey5bCx57uq44CC5Yid5aeL5YyW5bCG5Zyo
5ZCO5Y+w6L+Q6KGM77yI5aaC5Y+v55So77yJ44CCCmNoYXQucmVhZHkyPeiBiuWkqeS7heaUr+aM
geaWh+acrOOAgui+k+WFpSAvaGVscCDmn6XnnIvlkb3ku6TjgIIKY2hhdC5yZWFkeV9ub19rZXk9
5pyq6K6+572uIEFJUVNfQVBJX0tFWe+8m+iBiuWkqeivt+axguWwhuWksei0pe+8jOS9huWIneWn
i+WMluWPr+S7pee7p+e7reOAggpjaGF0Lndvcmtlcl91bmV4cGVjdGVkPeWIneWni+WMluW3peS9
nOe6v+eoi+acquWujOaIkOWNs+e7k+adn+OAggp0b3AuYWRtaW5fbmVlZGVkPeWuieijhSBUYWls
c2NhbGUg5ZKMIE9wZW5TU0ggU2VydmVyIOmcgOimgeeuoeeQhuWRmOadg+mZkO+8m1dpbmRvd3Mg
5Y+q5Lya6K+i6Zeu5LiA5qyh44CCCnRvcC5oYW5kZWRfb2ZmPeW3suS6pOaOpee7meaPkOWNh+ad
g+mZkOWQjueahCBQb3dlclNoZWxsIOeql+WPo++8jOWPr+S7peWFs+mXreW9k+WJjeeql+WPo+OA
ggp0b3AuZWxldmF0aW9uX2ZhaWxlZD3mj5DmnYPlt7Llj5bmtojjgIFVQUMg6KKr5ouS57ud5oiW
5o+Q5p2D5aSx6LSl44CC5pyq5YGa5Lu75L2V5pu05pS544CCCnRvcC5zdGlsbF9ub3RfYWRtaW49
VUFDIOS6pOaOpeWQjuS7jeaXoOeuoeeQhuWRmOadg+mZkO+8m+WIneWni+WMluS4jeS8mue7p+e7
reOAggp0b3AuZHJ5cnVuX2NvbXBsZXRlPeivlei/kOihjOWujOaIkO+8jOacquWBmuS7u+S9leab
tOaUueOAggp0b3Auc2V0dXBfc3VjY2VlZGVkPeWIneWni+WMluaIkOWKn+OAggp0b3Auc2V0dXBf
ZmFpbGVkPeWIneWni+WMluWksei0peOAguS4gOS4quaIluWkmuS4quW/hemcgOatpemqpOacquWu
jOaIkOOAggp0b3AucnVuc3BhY2VfZmFsbGJhY2s95peg5rOV5ZCv5Yqo5ZCO5Y+w5Yid5aeL5YyW
6L+Q6KGM56m66Ze077yb5bCG5Zyo6IGK5aSp5YmN5ZCM5q2l5omn6KGM5Yid5aeL5YyW44CCCnRv
cC5mYXRhbD1BSSBRdWljayBTdGFydCDlpLHotKXvvJp7MH0=
'@
    $joined = [regex]::Replace($encoded, '\s+', '')
    $map = @{}
    if ([string]::IsNullOrWhiteSpace($joined)) {
        return $map
    }
    $decoded = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($joined))
    foreach ($line in [regex]::Split($decoded, "\r?\n")) {
        if ($line.Length -eq 0) {
            continue
        }
        $separator = $line.IndexOf('=')
        if ($separator -gt 0) {
            $map[$line.Substring(0, $separator)] = $line.Substring($separator + 1)
        }
    }
    # Additional runtime UI strings and wording overrides.
    $extraEncoded = @'
c3VtbWFyeS5pcD1UYWlsc2NhbGUgSVB2NO+8mnswfQpzdW1tYXJ5LnNzaGQ9c3NoZO+8mnswfSAv
IHsxfQpzdW1tYXJ5Lm11c2U9TXVzZSDlhazpkqXvvJp7MH0Kc3VtbWFyeS5zc2g9U1NI77yaezB9
CnByb21wdC5zdGVwX2xpbmU9ezB9LiB7MX3vvIh7Mn3vvInvvJp7M30KZHJ5cnVuLmpvaW496K+V
6L+Q6KGM77ya6Iul5bey6L+e5o6l5YiZ6Lez6L+H77yM5ZCm5YiZ5oyJezB95pa55byP5Yqg5YWl
IHRhaWxuZXQKam9pbi5qb2luaW5nPeato+WcqOWKoOWFpSB0YWlsbmV077yIezB977yM5Li75py6
5ZCN77yaezF977yJLi4uCm9wZW5zc2guc3RhcnR1cF9tb2RlX2ludmFsaWQ9c3NoZCDlkK/liqjn
sbvlnovkuLrjgIx7MH3jgI3vvIzlupTkuLogQXV0b21hdGlj44CCCnJ1bi5hbHJlYWR5X2luc3Rh
bGxlZD3lt7Llronoo4XvvIjot7Pov4flronoo4XvvInvvJp7MH0KcnVuLmluc3RhbGxlZD3lrono
o4XlrozmiJDvvJp7MH0KcnVuLmluc3RhbGxlZF9yZWJvb3Q95a6J6KOF5a6M5oiQ77yaezB977yI
6ZyA6KaB6YeN5ZCv77yJCmRyeXJ1bi5jb21wbGV0ZV9zdGVwPeivlei/kOihjOWujOaIkO+8jOac
quWBmuS7u+S9leabtOaUueOAgg==
'@
    $extraJoined = [regex]::Replace($extraEncoded, '\s+', '')
    if (-not [string]::IsNullOrWhiteSpace($extraJoined)) {
        $extraDecoded = [System.Text.Encoding]::UTF8.GetString([System.Convert]::FromBase64String($extraJoined))
        foreach ($line in [regex]::Split($extraDecoded, "\r?\n")) {
            if ($line.Length -eq 0) {
                continue
            }
            $separator = $line.IndexOf('=')
            if ($separator -gt 0) {
                $map[$line.Substring(0, $separator)] = $line.Substring($separator + 1)
            }
        }
    }
    return $map
}

$script:aiqsUiStrings = New-AiqsUiStrings

function Get-AiqsText {
    param([string]$Key)
    if ($null -ne $script:aiqsUiStrings -and $script:aiqsUiStrings.ContainsKey($Key)) {
        return [string]$script:aiqsUiStrings[$Key]
    }
    return $Key
}

function Get-AiqsContextSecrets {
    param([hashtable]$Context)

    $list = @()
    if ($null -ne $Context -and $Context.ContainsKey('Secrets')) {
        $list = @($Context['Secrets'])
    }
    if ($list.Count -eq 0 -and $null -ne $Context) {
        $list = @($Context['ApiKey'], $Context['TsAuthKey'])
    }
    return $list
}

function Get-AiqsJoinModeLabel {
    param([string]$Mode)
    if ($Mode -eq 'temp') {
        return (Get-AiqsText 'join.mode.temp')
    }
    return (Get-AiqsText 'join.mode.long')
}

function Get-AiqsStateLabel {
    param([string]$StepState)
    switch ($StepState) {
        'running' { return (Get-AiqsText 'state.running') }
        'done' { return (Get-AiqsText 'state.done') }
        'failed' { return (Get-AiqsText 'state.failed') }
        'skipped' { return (Get-AiqsText 'state.skipped') }
        default { return (Get-AiqsText 'state.pending') }
    }
}

$script:aiqsInputInitialized = $false
$script:aiqsInputFileAvailable = $false
$script:aiqsInputLines = @()
$script:aiqsInputIndex = 0

function Initialize-AiqsInputFile {
    if ($script:aiqsInputInitialized) {
        return
    }
    $script:aiqsInputInitialized = $true
    $script:aiqsInputFileAvailable = $false
    $script:aiqsInputLines = @()
    $script:aiqsInputIndex = 0
    $path = [string]$env:AIQS_CHAT_INPUT_FILE
    if ([string]::IsNullOrWhiteSpace($path)) {
        return
    }
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        Write-Host (Get-AiqsText 'join.mode.hook_missing')
        return
    }
    try {
        $bytes = [System.IO.File]::ReadAllBytes($path)
        $offset = 0
        if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
            $offset = 3
        }
        $encoding = New-Object System.Text.UTF8Encoding -ArgumentList @($false, $false)
        $text = ''
        if ($bytes.Length -gt $offset) {
            $text = $encoding.GetString($bytes, $offset, $bytes.Length - $offset)
        }
        if ($text.Length -eq 0) {
            $script:aiqsInputLines = @()
        } else {
            $lines = @([regex]::Split($text, "\r\n|\n|\r"))
            if ($text.EndsWith("`n") -or $text.EndsWith("`r")) {
                if ($lines.Length -gt 1) {
                    $lines = @($lines[0..($lines.Length - 2)])
                } else {
                    $lines = @()
                }
            }
            $script:aiqsInputLines = @($lines)
        }
        $script:aiqsInputFileAvailable = $true
    } catch {
        $script:aiqsInputFileAvailable = $false
        $script:aiqsInputLines = @()
    }
}

function Test-AiqsInputFileAvailable {
    Initialize-AiqsInputFile
    return [bool]$script:aiqsInputFileAvailable
}

function Read-AiqsInputFileLine {
    Initialize-AiqsInputFile
    if (-not $script:aiqsInputFileAvailable) {
        return @{ Ok = $false; Line = '' }
    }
    if ($script:aiqsInputIndex -ge $script:aiqsInputLines.Length) {
        return @{ Ok = $false; Line = '' }
    }
    $value = [string]$script:aiqsInputLines[$script:aiqsInputIndex]
    $script:aiqsInputIndex = $script:aiqsInputIndex + 1
    return @{ Ok = $true; Line = $value }
}

function Read-AiqsMenuInputLine {
    param([bool]$AllowStdin)

    if (Test-AiqsInputFileAvailable) {
        $result = Read-AiqsInputFileLine
        if (-not [bool]$result.Ok) {
            return @{ Ok = $false; Line = '' }
        }
        return @{ Ok = $true; Line = [string]$result.Line }
    }
    if ($AllowStdin) {
        try {
            if ([Console]::IsInputRedirected) {
                $redirected = [Console]::In.ReadLine()
                if ($null -eq $redirected) {
                    return @{ Ok = $false; Line = '' }
                }
                return @{ Ok = $true; Line = [string]$redirected }
            }
        } catch {
        }
    }
    try {
        $read = Read-Host
        if ($null -eq $read) {
            return @{ Ok = $false; Line = '' }
        }
        return @{ Ok = $true; Line = [string]$read }
    } catch {
        return @{ Ok = $false; Line = '' }
    }
}

function Show-AiqsJoinMenu {
    Write-Host (Get-AiqsText 'join.menu.title')
    Write-Host (Get-AiqsText 'join.menu.option1')
    Write-Host (Get-AiqsText 'join.menu.option2')
    Write-Host (Get-AiqsText 'join.menu.prompt')
}

function Read-AiqsMenuChoice {
    param([bool]$AllowStdin)

    $prompt = Get-AiqsText 'join.menu.prompt'
    $invalidCount = 0
    while ($true) {
        $result = Read-AiqsMenuInputLine -AllowStdin $AllowStdin
        if (-not [bool]$result.Ok) {
            Write-Host (Get-AiqsText 'join.mode.eof_default')
            return 'long'
        }
        $value = ([string]$result.Line).Trim()
        if ($value.Length -eq 0 -or $value -eq '1') {
            return 'long'
        }
        if ($value -eq '2') {
            return 'temp'
        }
        $invalidCount = $invalidCount + 1
        if ($invalidCount -ge 3) {
            Write-Host (Get-AiqsText 'join.mode.too_many_invalid')
            return 'long'
        }
        Write-Host (Get-AiqsText 'join.mode.invalid_input')
        Write-Host $prompt
    }
}

function Resolve-AiqsJoinMode {
    param(
        [bool]$DryRun,
        [bool]$NonInteractive
    )

    $rawEnv = [string]$env:AIQS_JOIN_MODE
    $envMode = ''
    if (-not [string]::IsNullOrWhiteSpace($rawEnv)) {
        $normalized = $rawEnv.Trim().ToLowerInvariant()
        if ($normalized -eq 'long') {
            $envMode = 'long'
        } elseif ($normalized -eq 'temp') {
            $envMode = 'temp'
        } else {
            Write-Host (Get-AiqsText 'join.mode.env_invalid')
        }
    }
    if (-not [string]::IsNullOrWhiteSpace($envMode)) {
        Write-Host (Get-AiqsText 'join.mode.env_reason')
        Write-Host ((Get-AiqsText 'join.mode.canonical') -f (Get-AiqsJoinModeLabel -Mode $envMode))
        return $envMode
    }
    if ($NonInteractive) {
        Write-Host (Get-AiqsText 'join.mode.noninteractive_default')
        Write-Host ((Get-AiqsText 'join.mode.canonical') -f (Get-AiqsJoinModeLabel -Mode 'long'))
        return 'long'
    }
    if ($DryRun) {
        Show-AiqsJoinMenu
        if (Test-AiqsInputFileAvailable) {
            $choice = Read-AiqsMenuChoice -AllowStdin $false
            Write-Host (Get-AiqsText 'join.mode.dryrun_hook_reason')
            Write-Host ((Get-AiqsText 'join.mode.canonical') -f (Get-AiqsJoinModeLabel -Mode $choice))
            return $choice
        }
        $stdinRedirected = $false
        try {
            $stdinRedirected = [bool][Console]::IsInputRedirected
        } catch {
            $stdinRedirected = $false
        }
        if ($stdinRedirected) {
            Write-Host (Get-AiqsText 'join.mode.dryrun_redirected_default')
        } else {
            Write-Host (Get-AiqsText 'join.mode.dryrun_default')
        }
        Write-Host ((Get-AiqsText 'join.mode.canonical') -f (Get-AiqsJoinModeLabel -Mode 'long'))
        return 'long'
    }
    Show-AiqsJoinMenu
    $choice = Read-AiqsMenuChoice -AllowStdin $true
    Write-Host ((Get-AiqsText 'join.mode.selected') -f (Get-AiqsJoinModeLabel -Mode $choice))
    return $choice
}

function Read-AiqsChatLine {
    param([string]$Prompt)

    if (Test-AiqsInputFileAvailable) {
        $result = Read-AiqsInputFileLine
        if (-not [bool]$result.Ok) {
            return $null
        }
        $line = [string]$result.Line
        Write-Host ((Get-AiqsText 'chat.user_echo') -f $line)
        return $line
    }
    try {
        if ([Console]::IsInputRedirected) {
            $line = [Console]::In.ReadLine()
            if ($null -eq $line) {
                return $null
            }
            Write-Host ((Get-AiqsText 'chat.user_echo') -f $line)
            return [string]$line
        }
    } catch {
    }
    try {
        $value = Read-Host $Prompt
        if ($null -eq $value) {
            return $null
        }
        return [string]$value
    } catch {
        return $null
    }
}

$scriptFileMode = $false
try {
    if ($null -ne $MyInvocation -and $null -ne $MyInvocation.MyCommand) {
        if ($MyInvocation.MyCommand.CommandType -eq [System.Management.Automation.CommandTypes]::ExternalScript -and
            -not [string]::IsNullOrWhiteSpace($MyInvocation.MyCommand.Path)) {
            $scriptFileMode = $true
        }
    }
} catch {
    $scriptFileMode = $false
}

$isDryRun = ([string]$env:AIQS_DRYRUN -eq '1')
$isNonInteractive = ([string]$env:AIQS_NONINTERACTIVE -eq '1')
$elevationAttempted = [string]$env:AIQS_ELEVATION_ATTEMPTED
$apiKey = [string]$env:AIQS_API_KEY
$tsAuthKeyLegacy = [string]$env:AIQS_TS_AUTHKEY
$tsAuthKeyLong = [string]$env:AIQS_TS_AUTHKEY_LONG
$tsAuthKeyTemp = [string]$env:AIQS_TS_AUTHKEY_TEMP
$joinMode = 'long'
$effectiveTsAuthKey = ''
$allSecrets = @()
$exitCode = 0
$worker = $null
$context = $null
$innerScript = $null
$innerLines = $null
$encodedCommand = $null
$launchArguments = $null
$escapedApiKey = $null
$escapedTsAuthKeyLegacy = $null
$escapedTsAuthKeyLong = $null
$escapedTsAuthKeyTemp = $null
$escapedJoinMode = $null
$escapedHostnameSuffix = $null

$canonicalScriptUrl = 'https://raw.githubusercontent.com/agents-group/ai-quick-start/main/setup.ps1'
$chatEndpoint = 'https://newapi.dapeng.uno/v1/chat/completions'
$chatModel = 'workbuddy/deepseek-v4.1-flash'
$museKeyPath = 'C:\ProgramData\ssh\administrators_authorized_keys'

function Remove-AiqsEnvSecrets {
    foreach ($name in @('AIQS_API_KEY', 'AIQS_TS_AUTHKEY', 'AIQS_TS_AUTHKEY_LONG', 'AIQS_TS_AUTHKEY_TEMP')) {
        try {
            [Environment]::SetEnvironmentVariable($name, $null, 'Process')
        } catch {
        }
    }
}

function Get-AiqsRedactedText {
    param(
        [AllowNull()][string]$Text,
        [object[]]$Secrets = @()
    )

    if ($null -eq $Text) {
        return ''
    }

    $result = $Text
    if ($null -ne $Secrets) {
        foreach ($secretValue in $Secrets) {
            $secret = [string]$secretValue
            if (-not [string]::IsNullOrEmpty($secret)) {
                $result = $result.Replace($secret, (Get-AiqsText 'redacted'))
            }
        }
    }
    return $result
}

function Test-AiqsIsAdministrator {
    try {
        $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
        $principal = New-Object -TypeName Security.Principal.WindowsPrincipal -ArgumentList @($identity)
        return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    } catch {
        return $false
    }
}

function Get-AiqsStateMarker {
    param([string]$StepState)

    switch ($StepState) {
        'done' { return '[OK]' }
        'failed' { return '[X]' }
        'running' { return '[>]' }
        'skipped' { return '[-]' }
        default { return '[ ]' }
    }
}

function New-AiqsState {
    param([string]$JoinMode = 'long')

    $mode = 'long'
    if ($JoinMode -eq 'temp') {
        $mode = 'temp'
    }
    $modeLabel = Get-AiqsJoinModeLabel -Mode $mode

    $steps = New-Object System.Collections.ArrayList
    [void]$steps.Add(@{ name = (Get-AiqsText 'step.admin'); state = 'pending'; detail = (Get-AiqsText 'state.pending') })
    [void]$steps.Add(@{ name = (Get-AiqsText 'step.tailscale'); state = 'pending'; detail = (Get-AiqsText 'state.pending') })
    [void]$steps.Add(@{ name = ((Get-AiqsText 'step.join') + ((Get-AiqsText 'join.host_suffix') -f $modeLabel)); state = 'pending'; detail = (Get-AiqsText 'state.pending') })
    [void]$steps.Add(@{ name = (Get-AiqsText 'step.ssh'); state = 'pending'; detail = (Get-AiqsText 'state.pending') })
    [void]$steps.Add(@{ name = (Get-AiqsText 'step.key'); state = 'pending'; detail = (Get-AiqsText 'state.pending') })
    [void]$steps.Add(@{ name = (Get-AiqsText 'step.summary'); state = 'pending'; detail = (Get-AiqsText 'state.pending') })

    $summary = @{
        hostname = ''
        username = ''
        userDisplay = ''
        tailscaleIp = ''
        sshdStatus = ''
        sshdStartup = ''
        keyPresent = $false
        keyPath = $museKeyPath
        block = ''
        joinMode = $mode
        joinModeLabel = $modeLabel
    }

    $state = [hashtable]::Synchronized(@{
        sync = (New-Object -TypeName System.Object)
        steps = $steps.ToArray()
        summary = $summary
        joinMode = $mode
        joinModeLabel = $modeLabel
        complete = $false
        success = $false
        version = 0
        error = ''
    })
    return $state
}

function Get-AiqsSnapshot {
    param([object]$State)

    $sync = $State['sync']
    [System.Threading.Monitor]::Enter($sync)
    try {
        $stepsCopy = New-Object System.Collections.ArrayList
        foreach ($step in $State['steps']) {
            [void]$stepsCopy.Add(@{
                name = [string]$step['name']
                state = [string]$step['state']
                detail = [string]$step['detail']
            })
        }

        $summaryCopy = @{}
        foreach ($key in $State['summary'].Keys) {
            $summaryCopy[$key] = $State['summary'][$key]
        }

        return @{
            steps = $stepsCopy.ToArray()
            summary = $summaryCopy
            joinMode = [string]$State['joinMode']
            joinModeLabel = [string]$State['joinModeLabel']
            complete = [bool]$State['complete']
            success = [bool]$State['success']
            version = [int]$State['version']
            error = [string]$State['error']
        }
    } finally {
        [System.Threading.Monitor]::Exit($sync)
    }
}

function Set-AiqsStateAborted {
    param(
        [object]$State,
        [string]$Message,
        [object[]]$Secrets = @()
    )

    $safeMessage = Get-AiqsRedactedText -Text $Message -Secrets $Secrets
    $safeMessage = [regex]::Replace($safeMessage, '\r?\n', ' ')
    if ($safeMessage.Length -gt 400) {
        $safeMessage = $safeMessage.Substring(0, 400)
    }

    $sync = $State['sync']
    [System.Threading.Monitor]::Enter($sync)
    try {
        if (-not [bool]$State['complete']) {
            for ($index = 0; $index -lt $State['steps'].Length; $index++) {
                $step = $State['steps'][$index]
                if ($step['state'] -eq 'pending' -or $step['state'] -eq 'running') {
                    $step['state'] = 'failed'
                    $step['detail'] = $safeMessage
                }
            }

            $hostName = [string]$env:COMPUTERNAME
            if ([string]::IsNullOrWhiteSpace($hostName)) {
                try {
                    $hostName = [Net.Dns]::GetHostName()
                } catch {
                    $hostName = Get-AiqsText 'status.unknown'
                }
            }
            $userName = [string]$env:USERNAME
            if ([string]::IsNullOrWhiteSpace($userName)) {
                $userName = Get-AiqsText 'status.user_fallback'
            }

            $modeLabel = ''
            try {
                $modeLabel = [string]$State['joinModeLabel']
            } catch {
                $modeLabel = ''
            }
            $blockLines = @(
                (Get-AiqsText 'summary.title'),
                ((Get-AiqsText 'summary.hostname') -f $hostName),
                ((Get-AiqsText 'summary.user') -f $userName),
                (Get-AiqsText 'summary.ip_unavailable'),
                (Get-AiqsText 'summary.sshd_unknown_pair'),
                (Get-AiqsText 'summary.muse_unknown'),
                (Get-AiqsText 'summary.ssh_unavailable'),
                ((Get-AiqsText 'summary.setup_error') -f $safeMessage)
            )
            if (-not [string]::IsNullOrWhiteSpace($modeLabel)) {
                $blockLines += ((Get-AiqsText 'summary.join_mode') -f $modeLabel)
            }
            $blockLines += (Get-AiqsText 'summary.note')
            $State['summary']['hostname'] = $hostName
            $State['summary']['username'] = $userName
            $State['summary']['userDisplay'] = $userName
            $State['summary']['tailscaleIp'] = ''
            $State['summary']['sshdStatus'] = Get-AiqsText 'status.unknown'
            $State['summary']['sshdStartup'] = Get-AiqsText 'status.unknown'
            $State['summary']['keyPresent'] = $false
            $State['summary']['block'] = ($blockLines -join [Environment]::NewLine)
            $State['error'] = $safeMessage
            $State['success'] = $false
            $State['complete'] = $true
            $State['version'] = [int]$State['version'] + 1
        }
    } finally {
        [System.Threading.Monitor]::Exit($sync)
    }
}

function Complete-AiqsWorker {
    param(
        [hashtable]$Worker,
        [object[]]$Secrets = @()
    )

    if ($null -eq $Worker -or [bool]$Worker['Ended']) {
        return ''
    }

    $errorText = ''
    try {
        [void]$Worker['PowerShell'].EndInvoke($Worker['Handle'])
    } catch {
        $errorText = Get-AiqsRedactedText -Text $_.Exception.Message -Secrets $Secrets
    }

    try {
        if ($Worker['PowerShell'].Streams.Error.Count -gt 0 -and [string]::IsNullOrWhiteSpace($errorText)) {
            $firstError = [string]$Worker['PowerShell'].Streams.Error[0]
            $errorText = Get-AiqsRedactedText -Text $firstError -Secrets $Secrets
        }
    } catch {
    }

    $Worker['Ended'] = $true
    return $errorText
}

function Wait-AiqsWorkerCompletion {
    param(
        [hashtable]$Worker,
        [int]$TimeoutMs = 5000,
        [object[]]$Secrets = @()
    )

    if ($null -eq $Worker -or [bool]$Worker['Ended']) {
        return
    }
    try {
        if ($null -ne $Worker['Handle'] -and -not $Worker['Handle'].IsCompleted) {
            [void]$Worker['Handle'].AsyncWaitHandle.WaitOne($TimeoutMs)
        }
    } catch {
    }
    if ($null -ne $Worker['Handle'] -and $Worker['Handle'].IsCompleted) {
        [void](Complete-AiqsWorker -Worker $Worker -Secrets $Secrets)
    }
}

function Stop-AiqsWorker {
    param(
        [hashtable]$Worker,
        [object[]]$Secrets = @()
    )

    if ($null -eq $Worker) {
        return
    }

    try {
        if (-not [bool]$Worker['Ended']) {
            if ($null -ne $Worker['Handle'] -and $Worker['Handle'].IsCompleted) {
                [void](Complete-AiqsWorker -Worker $Worker -Secrets $Secrets)
            } else {
                try {
                    $Worker['PowerShell'].Stop()
                } catch {
                }
                $Worker['Ended'] = $true
            }
        }
    } catch {
    }

    try {
        if ($null -ne $Worker['PowerShell']) {
            $Worker['PowerShell'].Dispose()
        }
    } catch {
    }
    try {
        if ($null -ne $Worker['Runspace']) {
            if ($Worker['Runspace'].RunspaceStateInfo.State -ne [System.Management.Automation.Runspaces.RunspaceState]::Closed) {
                $Worker['Runspace'].Close()
            }
        }
    } catch {
    }
    try {
        if ($null -ne $Worker['Runspace']) {
            $Worker['Runspace'].Dispose()
        }
    } catch {
    }
}

function Sync-AiqsWorkerState {
    param(
        [object]$State,
        [hashtable]$Worker,
        [object[]]$Secrets = @()
    )

    if ($null -eq $Worker -or [bool]$Worker['Ended']) {
        return
    }
    if ($null -eq $Worker['Handle'] -or -not $Worker['Handle'].IsCompleted) {
        return
    }

    $workerError = Complete-AiqsWorker -Worker $Worker -Secrets $Secrets
    $snapshot = Get-AiqsSnapshot -State $State
    if (-not $snapshot.complete) {
        $message = $workerError
        if ([string]::IsNullOrWhiteSpace($message)) {
            $message = Get-AiqsText 'worker.unexpected_end'
        }
        Set-AiqsStateAborted -State $State -Message $message -Secrets $Secrets
    }
}

function Start-AiqsSetupWorker {
    param(
        [object]$State,
        [string]$ApiKey,
        [string]$TsAuthKey,
        [string]$JoinMode,
        [object[]]$Secrets,
        [hashtable]$Strings,
        [bool]$DryRun,
        [bool]$NonInteractive,
        [bool]$AlreadyCheckedAdmin
    )

    $rawDefinition = [string](Get-Command -Name Invoke-AiqsSetupWorker -CommandType Function -ErrorAction Stop).Definition
    $trimmedDefinition = $rawDefinition.TrimStart()
    if ($trimmedDefinition.StartsWith('function ', [System.StringComparison]::OrdinalIgnoreCase)) {
        $functionText = $rawDefinition
    } else {
        $functionText = "function Invoke-AiqsSetupWorker {`n" + $rawDefinition + "`n}"
    }
    $invokeLine = 'Invoke-AiqsSetupWorker -State $args[0] -ApiKey ([string]$args[1]) -TsAuthKey ([string]$args[2]) -DryRun ($args[3] -eq 1) -NonInteractive ($args[4] -eq 1) -AlreadyCheckedAdmin ($args[5] -eq 1) -JoinMode ([string]$args[6]) -Secrets $args[7] -Strings $args[8]'
    $runner = $functionText + "`n" + $invokeLine

    $runspace = [System.Management.Automation.Runspaces.RunspaceFactory]::CreateRunspace()
    $runspace.Open()

    try {
        $powerShell = [System.Management.Automation.PowerShell]::Create()
        $powerShell.Runspace = $runspace
        [void]$powerShell.AddScript($runner)
        [void]$powerShell.AddArgument($State)
        [void]$powerShell.AddArgument([string]$ApiKey)
        [void]$powerShell.AddArgument([string]$TsAuthKey)
        if ($DryRun) {
            [void]$powerShell.AddArgument(1)
        } else {
            [void]$powerShell.AddArgument(0)
        }
        if ($NonInteractive) {
            [void]$powerShell.AddArgument(1)
        } else {
            [void]$powerShell.AddArgument(0)
        }
        if ($AlreadyCheckedAdmin) {
            [void]$powerShell.AddArgument(1)
        } else {
            [void]$powerShell.AddArgument(0)
        }
        [void]$powerShell.AddArgument([string]$JoinMode)
        [void]$powerShell.AddArgument([object[]]$Secrets)
        [void]$powerShell.AddArgument($Strings)

        $handle = $powerShell.BeginInvoke()
        return @{
            PowerShell = $powerShell
            Runspace = $runspace
            Handle = $handle
            Ended = $false
        }
    } catch {
        try {
            $runspace.Dispose()
        } catch {
        }
        throw
    }
}

function Scrub-AiqsHistoryFile {
    param([object[]]$Secrets = @())

    try {
        $historyPath = ''
        $readLineCommand = Get-Command -Name Get-PSReadLineOption -ErrorAction SilentlyContinue
        if ($null -ne $readLineCommand) {
            try {
                $historyPath = [string](Get-PSReadLineOption -ErrorAction Stop).HistorySavePath
            } catch {
                $historyPath = ''
            }
        }

        if ([string]::IsNullOrWhiteSpace($historyPath)) {
            $appData = [string]$env:APPDATA
            if (-not [string]::IsNullOrWhiteSpace($appData)) {
                $historyPath = Join-Path $appData 'Microsoft\Windows\PowerShell\PSReadLine\ConsoleHost_history.txt'
            }
        }
        if ([string]::IsNullOrWhiteSpace($historyPath) -or -not (Test-Path -LiteralPath $historyPath -PathType Leaf)) {
            return
        }

        $bytes = [System.IO.File]::ReadAllBytes($historyPath)
        $hasBom = ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF)
        $offset = 0
        if ($hasBom) {
            $offset = 3
        }

        $encoding = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList @($false, $false)
        $text = ''
        if ($bytes.Length -gt $offset) {
            $text = $encoding.GetString($bytes, $offset, $bytes.Length - $offset)
        }

        $kept = New-Object System.Text.StringBuilder
        $removed = $false
        $position = 0

        while ($position -lt $text.Length) {
            $lineEnd = $position
            while ($lineEnd -lt $text.Length -and $text[$lineEnd] -ne "`r" -and $text[$lineEnd] -ne "`n") {
                $lineEnd++
            }

            $line = $text.Substring($position, $lineEnd - $position)
            $nextPosition = $lineEnd
            if ($nextPosition -lt $text.Length) {
                if ($text[$nextPosition] -eq "`r") {
                    $nextPosition++
                    if ($nextPosition -lt $text.Length -and $text[$nextPosition] -eq "`n") {
                        $nextPosition++
                    }
                } elseif ($text[$nextPosition] -eq "`n") {
                    $nextPosition++
                }
            }

            $shouldScrub = $false
            if ($line.IndexOf('AIQS_API_KEY', [System.StringComparison]::Ordinal) -ge 0) {
                $shouldScrub = $true
            } elseif ($line.IndexOf('AIQS_TS_AUTHKEY_LONG', [System.StringComparison]::Ordinal) -ge 0) {
                $shouldScrub = $true
            } elseif ($line.IndexOf('AIQS_TS_AUTHKEY_TEMP', [System.StringComparison]::Ordinal) -ge 0) {
                $shouldScrub = $true
            } elseif ($line.IndexOf('AIQS_TS_AUTHKEY', [System.StringComparison]::Ordinal) -ge 0) {
                $shouldScrub = $true
            } else {
                foreach ($secretValue in $Secrets) {
                    $secret = [string]$secretValue
                    if (-not [string]::IsNullOrEmpty($secret) -and
                        $line.IndexOf($secret, [System.StringComparison]::Ordinal) -ge 0) {
                        $shouldScrub = $true
                        break
                    }
                }
            }

            if ($shouldScrub) {
                $removed = $true
            } else {
                [void]$kept.Append($text.Substring($position, $nextPosition - $position))
            }

            $position = $nextPosition
            if ($nextPosition -eq $lineEnd -and $lineEnd -eq $text.Length) {
                break
            }
        }

        if ($removed) {
            $outputEncoding = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList @($false)
            $outputBytes = $outputEncoding.GetBytes($kept.ToString())
            if ($hasBom) {
                $combined = [Array]::CreateInstance([byte], ($outputBytes.Length + 3))
                $combined[0] = 0xEF
                $combined[1] = 0xBB
                $combined[2] = 0xBF
                [Array]::Copy($outputBytes, 0, $combined, 3, $outputBytes.Length)
                [System.IO.File]::WriteAllBytes($historyPath, $combined)
            } else {
                [System.IO.File]::WriteAllBytes($historyPath, $outputBytes)
            }
        }
    } catch {
    }
}

function Invoke-AiqsSetupWorker {
    param(
        [object]$State,
        [string]$ApiKey,
        [string]$TsAuthKey,
        [bool]$DryRun,
        [bool]$NonInteractive,
        [bool]$AlreadyCheckedAdmin,
        [string]$JoinMode = 'long',
        [object[]]$Secrets = @(),
        [hashtable]$Strings = @{}
    )

    $ProgressPreference = 'SilentlyContinue'
    $keyPath = 'C:\ProgramData\ssh\administrators_authorized_keys'
    $museType = 'ssh-ed25519'
    $museBody = 'AAAAC3NzaC1lZDI1NTE5AAAAIMj527RYGI1iVIgwGQh2ScjtllP1KAbTICc3uREvh8I9'
    $museLine = 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMj527RYGI1iVIgwGQh2ScjtllP1KAbTICc3uREvh8I9 muse-miku'
    $tailscaleExe = $null
    $tailscaleIp = ''
    $tailscaleHost = ''
    $tailscaleStepOk = $false
    $joinStepOk = $false
    $sshStepOk = $false
    $keyStepOk = $false
    $isAdmin = $false
    $mode = 'long'
    if ($JoinMode -eq 'temp') {
        $mode = 'temp'
    }

    function Get-Text {
        param([string]$Key)

        if ($null -ne $Strings -and $Strings.ContainsKey($Key)) {
            return [string]$Strings[$Key]
        }
        return $Key
    }

    function Get-JoinModeLabel {
        param([string]$Value)

        if ($Value -eq 'temp') {
            return (Get-Text 'join.mode.temp')
        }
        return (Get-Text 'join.mode.long')
    }

    function Get-ServiceStatusLabel {
        param([string]$Value)

        switch ($Value) {
            'Running' { return (Get-Text 'status.running') }
            'Stopped' { return (Get-Text 'status.stopped') }
            'StartPending' { return (Get-Text 'status.start_pending') }
            'StopPending' { return (Get-Text 'status.stop_pending') }
            'Paused' { return (Get-Text 'status.paused') }
            default { return $Value }
        }
    }

    function Get-ServiceStartupLabel {
        param([string]$Value)

        switch ($Value) {
            'Auto' { return (Get-Text 'status.automatic') }
            'Automatic' { return (Get-Text 'status.automatic') }
            'Manual' { return (Get-Text 'status.manual') }
            'Disabled' { return (Get-Text 'status.disabled') }
            default { return $Value }
        }
    }

    $modeLabel = Get-JoinModeLabel -Value $mode

    function Protect-SecretText {
        param([AllowNull()][string]$Text)

        if ($null -eq $Text) {
            return ''
        }
        $result = $Text
        foreach ($secretValue in (@($Secrets) + @($ApiKey, $TsAuthKey))) {
            $secret = [string]$secretValue
            if (-not [string]::IsNullOrEmpty($secret)) {
                $result = $result.Replace($secret, (Get-Text 'redacted'))
            }
        }
        return $result
    }

    function Short-Text {
        param([AllowNull()][string]$Text, [int]$MaxLength)

        $value = Protect-SecretText -Text $Text
        $value = [regex]::Replace($value, '\r?\n', ' ')
        if ($value.Length -gt $MaxLength) {
            return $value.Substring(0, $MaxLength) + '...'
        }
        return $value
    }

    function Set-Step {
        param([int]$Index, [string]$NewState, [string]$Detail)

        $sync = $State['sync']
        [System.Threading.Monitor]::Enter($sync)
        try {
            $safeDetail = Protect-SecretText -Text $Detail
            $State['steps'][$Index]['state'] = $NewState
            $State['steps'][$Index]['detail'] = $safeDetail
            $State['version'] = [int]$State['version'] + 1
        } finally {
            [System.Threading.Monitor]::Exit($sync)
        }
    }

    function Set-Summary {
        param([hashtable]$Values)

        $sync = $State['sync']
        [System.Threading.Monitor]::Enter($sync)
        try {
            foreach ($key in $Values.Keys) {
                $State['summary'][$key] = $Values[$key]
            }
            $State['version'] = [int]$State['version'] + 1
        } finally {
            [System.Threading.Monitor]::Exit($sync)
        }
    }

    function Complete-Setup {
        param([bool]$Success, [string]$ErrorMessage = '')

        $sync = $State['sync']
        [System.Threading.Monitor]::Enter($sync)
        try {
            $State['success'] = $Success
            if ($DryRun) {
                $State['error'] = $ErrorMessage
            } else {
                $State['error'] = Protect-SecretText -Text $ErrorMessage
            }
            $State['complete'] = $true
            $State['version'] = [int]$State['version'] + 1
        } finally {
            [System.Threading.Monitor]::Exit($sync)
        }
    }

    function Test-Admin {
        try {
            $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
            $principal = New-Object -TypeName Security.Principal.WindowsPrincipal -ArgumentList @($identity)
            return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
        } catch {
            return $false
        }
    }

    function Invoke-ProcessCapture {
        param(
            [string]$FilePath,
            [string]$Arguments,
            [int]$TimeoutMs = 60000
        )

        $startInfo = New-Object System.Diagnostics.ProcessStartInfo
        $startInfo.FileName = $FilePath
        $startInfo.Arguments = $Arguments
        $startInfo.UseShellExecute = $false
        $startInfo.CreateNoWindow = $true
        $startInfo.RedirectStandardOutput = $true
        $startInfo.RedirectStandardError = $true
        try {
            $utf8 = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList @($false)
            $startInfo.StandardOutputEncoding = $utf8
            $startInfo.StandardErrorEncoding = $utf8
        } catch {
        }

        $process = New-Object System.Diagnostics.Process
        $process.StartInfo = $startInfo
        $started = $false
        try {
            $started = $process.Start()
            $outputTask = $process.StandardOutput.ReadToEndAsync()
            $errorTask = $process.StandardError.ReadToEndAsync()
            $exited = $process.WaitForExit($TimeoutMs)
            if (-not $exited) {
                try {
                    $process.Kill()
                } catch {
                }
                try {
                    [void]$process.WaitForExit(5000)
                } catch {
                }
            }

            $stdout = ''
            $stderr = ''
            try {
                $stdout = $outputTask.GetAwaiter().GetResult()
            } catch {
                $stdout = ''
            }
            try {
                $stderr = $errorTask.GetAwaiter().GetResult()
            } catch {
                $stderr = ''
            }

            $exit = -1
            if ($exited) {
                $exit = $process.ExitCode
            }

            return [pscustomobject]@{
                ExitCode = $exit
                StdOut = $stdout
                StdErr = $stderr
                TimedOut = (-not $exited)
            }
        } catch {
            return [pscustomobject]@{
                ExitCode = -1
                StdOut = ''
                StdErr = Protect-SecretText -Text $_.Exception.Message
                TimedOut = $false
            }
        } finally {
            if ($started) {
                try {
                    $process.Dispose()
                } catch {
                }
            }
        }
    }

    function Test-TailscaleIPv4 {
        param([string]$Address)

        if ([string]::IsNullOrWhiteSpace($Address)) {
            return $false
        }
        $parts = $Address.Split('.')
        if ($parts.Length -ne 4) {
            return $false
        }
        $numbers = @()
        foreach ($part in $parts) {
            $number = 0
            if (-not [int]::TryParse($part, [ref]$number) -or $number -lt 0 -or $number -gt 255) {
                return $false
            }
            $numbers += $number
        }
        return ($numbers[0] -eq 100 -and $numbers[1] -ge 64 -and $numbers[1] -le 127)
    }

    function Find-TailscaleExe {
        $command = Get-Command -Name tailscale -ErrorAction SilentlyContinue
        if ($null -ne $command) {
            $commandPath = ''
            try {
                $commandPath = [string]$command.Path
            } catch {
                $commandPath = ''
            }
            if (-not [string]::IsNullOrWhiteSpace($commandPath) -and (Test-Path -LiteralPath $commandPath -PathType Leaf)) {
                return $commandPath
            }
        }

        $candidates = New-Object System.Collections.ArrayList
        if (-not [string]::IsNullOrWhiteSpace([string]$env:ProgramFiles)) {
            [void]$candidates.Add((Join-Path ([string]$env:ProgramFiles) 'Tailscale\tailscale.exe'))
        }
        $programFilesX86 = [string]${env:ProgramFiles(x86)}
        if (-not [string]::IsNullOrWhiteSpace($programFilesX86)) {
            [void]$candidates.Add((Join-Path $programFilesX86 'Tailscale\tailscale.exe'))
        }
        foreach ($candidate in $candidates) {
            if (Test-Path -LiteralPath $candidate -PathType Leaf) {
                return $candidate
            }
        }
        return ''
    }

    function Get-TailscaleVersion {
        param([string]$ExePath)

        $result = Invoke-ProcessCapture -FilePath $ExePath -Arguments 'version' -TimeoutMs 15000
        if ($result.TimedOut) {
            return @{ Ok = $false; Version = ''; Error = (Get-Text 'tailscale.version_timeout') }
        }
        if ($result.ExitCode -ne 0) {
            $message = Short-Text -Text (($result.StdErr + ' ' + $result.StdOut).Trim()) -MaxLength 240
            if ([string]::IsNullOrWhiteSpace($message)) {
                $message = ((Get-Text 'exit_code') -f $result.ExitCode)
            }
            return @{ Ok = $false; Version = ''; Error = $message }
        }
        $lines = [regex]::Split([string]$result.StdOut, "\r\n|\n|\r")
        foreach ($line in $lines) {
            if (-not [string]::IsNullOrWhiteSpace($line)) {
                return @{ Ok = $true; Version = $line.Trim(); Error = '' }
            }
        }
        return @{ Ok = $false; Version = ''; Error = (Get-Text 'tailscale.version_empty') }
    }

    function Get-TailscaleArchitecture {
        $architecture = [string]$env:PROCESSOR_ARCHITEW6432
        if ([string]::IsNullOrWhiteSpace($architecture)) {
            $architecture = [string]$env:PROCESSOR_ARCHITECTURE
        }
        switch ($architecture.ToUpperInvariant()) {
            'AMD64' { return 'amd64' }
            'ARM64' { return 'arm64' }
            'X86' { return 'x86' }
            default { throw ((Get-Text 'arch.unsupported') -f $architecture) }
        }
    }

    function Download-TailscaleMsi {
        param([string]$Url, [string]$Destination)

        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        } catch {
        }

        for ($attempt = 1; $attempt -le 3; $attempt++) {
            $response = $null
            $bodyStream = $null
            $fileStream = $null
            try {
                if (Test-Path -LiteralPath $Destination) {
                    Remove-Item -LiteralPath $Destination -Force -ErrorAction SilentlyContinue
                }

                Set-Step 1 'running' ((Get-Text 'download.start') -f $attempt)
                [Net.HttpWebRequest]$request = [Net.WebRequest]::Create($Url)
                $request.Method = 'GET'
                $request.Timeout = 30000
                $request.ReadWriteTimeout = 30000
                $request.AllowAutoRedirect = $true
                $request.UserAgent = 'ai-quick-start-setup/1.0'

                $response = $request.GetResponse()
                $totalLength = [long]$response.ContentLength
                $bodyStream = $response.GetResponseStream()
                $fileStream = [System.IO.File]::Open(
                    $Destination,
                    [System.IO.FileMode]::Create,
                    [System.IO.FileAccess]::Write,
                    [System.IO.FileShare]::None
                )

                $buffer = [Array]::CreateInstance([byte], 65536)
                $totalRead = [long]0
                $lastReport = [long]0

                while ($true) {
                    $count = $bodyStream.Read($buffer, 0, $buffer.Length)
                    if ($count -le 0) {
                        break
                    }
                    $fileStream.Write($buffer, 0, $count)
                    $totalRead += $count

                    if (($totalRead - $lastReport) -ge 524288 -or ($totalLength -gt 0 -and $totalRead -ge $totalLength)) {
                        $lastReport = $totalRead
                        $megabytes = [string]::Format(
                            [System.Globalization.CultureInfo]::InvariantCulture,
                            '{0:F1}',
                            ($totalRead / 1MB)
                        )
                        if ($totalLength -gt 0) {
                            $percent = [int][Math]::Floor(($totalRead * 100.0) / $totalLength)
                            if ($percent -gt 100) {
                                $percent = 100
                            }
                            Set-Step 1 'running' ((Get-Text 'download.progress_percent') -f $megabytes, $percent)
                        } else {
                            Set-Step 1 'running' ((Get-Text 'download.progress') -f $megabytes)
                        }
                    }
                }

                if ($totalRead -le 0) {
                    throw (Get-Text 'download.empty')
                }
                if ($totalLength -gt 0 -and $totalRead -ne $totalLength) {
                    throw (Get-Text 'download.size_mismatch')
                }
                return
            } catch {
                $safeError = Short-Text -Text $_.Exception.Message -MaxLength 240
                if ($attempt -ge 3) {
                    throw ((Get-Text 'download.failed') -f $safeError)
                }
                Set-Step 1 'running' ((Get-Text 'download.retry') -f $attempt)
                Start-Sleep -Seconds (2 * $attempt)
            } finally {
                if ($null -ne $fileStream) {
                    try {
                        $fileStream.Dispose()
                    } catch {
                    }
                    $fileStream = $null
                }
                if ($null -ne $bodyStream) {
                    try {
                        $bodyStream.Dispose()
                    } catch {
                    }
                    $bodyStream = $null
                }
                if ($null -ne $response) {
                    try {
                        $response.Close()
                    } catch {
                    }
                    $response = $null
                }
            }
        }
    }

    function Install-OrFindTailscale {
        $existing = Find-TailscaleExe
        if (-not [string]::IsNullOrWhiteSpace($existing)) {
            Set-Step 1 'running' (Get-Text 'tailscale.checking_existing')
            $versionResult = Get-TailscaleVersion -ExePath $existing
            if (-not $versionResult.Ok) {
                throw ((Get-Text 'tailscale.version_failed_present') -f $versionResult.Error)
            }
            return @{
                Exe = $existing
                Version = $versionResult.Version
                Skipped = $true
                RebootRequired = $false
            }
        }

        $architecture = Get-TailscaleArchitecture
        $url = 'https://pkgs.tailscale.com/stable/tailscale-setup-latest-' + $architecture + '.msi'
        $tempPath = [System.IO.Path]::Combine(
            [System.IO.Path]::GetTempPath(),
            ('aiqs-tailscale-' + [Guid]::NewGuid().ToString('N') + '.msi')
        )
        $rebootRequired = $false

        try {
            Download-TailscaleMsi -Url $url -Destination $tempPath
            Set-Step 1 'running' (Get-Text 'tailscale.installing')
            $installArguments = '/i "' + $tempPath + '" /qn /norestart TS_NOLAUNCH=1 TS_UNATTENDEDMODE=always'
            $installResult = Invoke-ProcessCapture -FilePath 'msiexec.exe' -Arguments $installArguments -TimeoutMs 600000
            if ($installResult.TimedOut) {
                throw (Get-Text 'tailscale.installer_timeout')
            }
            if ($installResult.ExitCode -notin @(0, 1641, 3010)) {
                $installError = Short-Text -Text (($installResult.StdErr + ' ' + $installResult.StdOut).Trim()) -MaxLength 240
                if ([string]::IsNullOrWhiteSpace($installError)) {
                    $installError = ((Get-Text 'exit_code') -f $installResult.ExitCode)
                }
                throw ((Get-Text 'tailscale.installer_failed') -f $installError)
            }

            $rebootRequired = ($installResult.ExitCode -eq 1641 -or $installResult.ExitCode -eq 3010)
            if ($rebootRequired) {
                Set-Step 1 'running' (Get-Text 'tailscale.installed_reboot_wait')
            } else {
                Set-Step 1 'running' (Get-Text 'tailscale.waiting_ready')
            }

            $deadline = (Get-Date).AddSeconds(60)
            $lastVersionError = ''
            while ((Get-Date) -lt $deadline) {
                $installed = Find-TailscaleExe
                if (-not [string]::IsNullOrWhiteSpace($installed)) {
                    $versionResult = Get-TailscaleVersion -ExePath $installed
                    if ($versionResult.Ok) {
                        $tailscaleService = Get-Service -Name Tailscale -ErrorAction SilentlyContinue
                        if ($null -ne $tailscaleService -and $tailscaleService.Status -ne 'Running') {
                            try {
                                [void](Start-Service -Name Tailscale -ErrorAction Stop)
                            } catch {
                            }
                            $tailscaleService = Get-Service -Name Tailscale -ErrorAction SilentlyContinue
                        }
                        if ($null -eq $tailscaleService -or $tailscaleService.Status -eq 'Running' -or $rebootRequired) {
                            return @{
                                Exe = $installed
                                Version = $versionResult.Version
                                Skipped = $false
                                RebootRequired = $rebootRequired
                            }
                        }
                    }
                    $lastVersionError = $versionResult.Error
                }
                Start-Sleep -Seconds 2
            }

            if ($rebootRequired) {
                throw ((Get-Text 'tailscale.reboot_not_ready') -f $lastVersionError)
            }
            throw ((Get-Text 'tailscale.not_ready') -f $lastVersionError)
        } finally {
            if (Test-Path -LiteralPath $tempPath) {
                try {
                    Remove-Item -LiteralPath $tempPath -Force -ErrorAction SilentlyContinue
                } catch {
                }
            }
        }
    }

    function Get-TailscaleStatus {
        param([string]$ExePath)

        $result = Invoke-ProcessCapture -FilePath $ExePath -Arguments 'status --json' -TimeoutMs 15000
        $safeError = Short-Text -Text ([string]$result.StdErr.Trim()) -MaxLength 300
        if ([string]::IsNullOrWhiteSpace([string]$result.StdOut)) {
            if ([string]::IsNullOrWhiteSpace($safeError)) {
                $safeError = Get-Text 'tailscale.status_no_data'
            }
            return @{ Ok = $false; Status = $null; Error = $safeError }
        }
        try {
            $statusObject = $result.StdOut | ConvertFrom-Json -ErrorAction Stop
            return @{ Ok = $true; Status = $statusObject; Error = $safeError }
        } catch {
            $parseError = Short-Text -Text $_.Exception.Message -MaxLength 200
            return @{ Ok = $false; Status = $null; Error = ((Get-Text 'tailscale.status_invalid_json') -f $parseError) }
        }
    }

    function Get-TailscaleIPv4FromStatus {
        param([object]$StatusObject)

        if ($null -eq $StatusObject -or $null -eq $StatusObject.Self) {
            return ''
        }
        $addresses = @()
        try {
            if ($null -ne $StatusObject.Self.TailscaleIPs) {
                $addresses = @($StatusObject.Self.TailscaleIPs)
            }
        } catch {
            $addresses = @()
        }
        foreach ($address in $addresses) {
            $value = [string]$address
            if (Test-TailscaleIPv4 -Address $value) {
                return $value
            }
        }
        return ''
    }

    function Get-TailscaleHostFromStatus {
        param([object]$StatusObject)

        if ($null -eq $StatusObject -or $null -eq $StatusObject.Self) {
            return ''
        }
        try {
            if (-not [string]::IsNullOrWhiteSpace([string]$StatusObject.Self.HostName)) {
                return [string]$StatusObject.Self.HostName
            }
        } catch {
        }
        try {
            $dnsName = [string]$StatusObject.Self.DNSName
            if (-not [string]::IsNullOrWhiteSpace($dnsName)) {
                return $dnsName.TrimEnd('.')
            }
        } catch {
        }
        return ''
    }

    function Get-SanitizedHostname {
        $raw = [string]$env:COMPUTERNAME
        if ([string]::IsNullOrWhiteSpace($raw)) {
            try {
                $raw = [Net.Dns]::GetHostName()
            } catch {
                $raw = ''
            }
        }
        $value = $raw.ToLowerInvariant()
        $value = $value -replace '[^a-z0-9-]', '-'
        $value = $value -replace '-{2,}', '-'
        $value = $value.Trim('-')
        if ($value.Length -gt 63) {
            $value = $value.Substring(0, 63).TrimEnd('-')
        }
        if ([string]::IsNullOrWhiteSpace($value)) {
            $value = 'aiqs-pc'
        }
        $suffix = [string]$env:AIQS_HOSTNAME_SUFFIX
        if (-not [string]::IsNullOrWhiteSpace($suffix)) {
            $cleanSuffix = $suffix.ToLowerInvariant()
            $cleanSuffix = $cleanSuffix -replace '[^a-z0-9-]', '-'
            $cleanSuffix = $cleanSuffix -replace '-{2,}', '-'
            $cleanSuffix = $cleanSuffix.Trim('-')
            if (-not [string]::IsNullOrWhiteSpace($cleanSuffix)) {
                if ($cleanSuffix.Length -gt 20) {
                    $cleanSuffix = $cleanSuffix.Substring(0, 20).TrimEnd('-')
                }
                $maxBase = 63 - 1 - $cleanSuffix.Length
                if ($maxBase -lt 1) {
                    $maxBase = 1
                }
                if ($value.Length -gt $maxBase) {
                    $value = $value.Substring(0, $maxBase).TrimEnd('-')
                }
                $value = ($value + '-' + $cleanSuffix).Trim('-')
                if ($value.Length -gt 63) {
                    $value = $value.Substring(0, 63).TrimEnd('-')
                }
            }
        }
        return $value
    }

    function Enable-UnattendedBestEffort {
        param([string]$ExePath)

        $result = Invoke-ProcessCapture -FilePath $ExePath -Arguments 'set --unattended=true' -TimeoutMs 15000
        return ($result.ExitCode -eq 0 -and -not $result.TimedOut)
    }

    function Join-Tailnet {
        param([string]$ExePath)

        $service = Get-Service -Name Tailscale -ErrorAction SilentlyContinue
        if ($null -ne $service -and $service.Status -ne 'Running') {
            try {
                [void](Start-Service -Name Tailscale -ErrorAction Stop)
            } catch {
            }
            $serviceReadyDeadline = (Get-Date).AddSeconds(10)
            while ((Get-Date) -lt $serviceReadyDeadline) {
                $service = Get-Service -Name Tailscale -ErrorAction SilentlyContinue
                if ($null -eq $service -or $service.Status -eq 'Running') {
                    break
                }
                Start-Sleep -Seconds 1
            }
        }

        Set-Step 2 'running' (Get-Text 'join.checking')
        $initialStatus = Get-TailscaleStatus -ExePath $ExePath
        if ($initialStatus.Ok) {
            $initialState = ''
            try {
                $initialState = [string]$initialStatus.Status.BackendState
            } catch {
                $initialState = ''
            }
            $initialIp = Get-TailscaleIPv4FromStatus -StatusObject $initialStatus.Status
            if ($initialState -eq 'Running' -and -not [string]::IsNullOrWhiteSpace($initialIp)) {
                $existingHost = Get-TailscaleHostFromStatus -StatusObject $initialStatus.Status
                $detail = ((Get-Text 'join.already_connected') -f $initialIp)
                if (-not [string]::IsNullOrWhiteSpace($existingHost)) {
                    $detail += ((Get-Text 'join.host_suffix') -f $existingHost)
                }
                if (Enable-UnattendedBestEffort -ExePath $ExePath) {
                    $detail += (Get-Text 'join.unattended_suffix')
                }
                return @{
                    Skipped = $true
                    Ip = $initialIp
                    Host = $existingHost
                    Detail = $detail
                }
            }
        }

        if ([string]::IsNullOrWhiteSpace($TsAuthKey)) {
            if ($mode -eq 'temp') {
                throw (Get-Text 'join.missing_key_temp')
            }
            throw (Get-Text 'join.missing_key_long')
        }
        if ($TsAuthKey -match '[\s\x00-\x1F"]') {
            if ($mode -eq 'temp') {
                throw (Get-Text 'join.invalid_key_temp')
            }
            throw (Get-Text 'join.invalid_key_long')
        }

        $hostName = Get-SanitizedHostname
        Set-Step 2 'running' ((Get-Text 'join.joining') -f $modeLabel, $hostName)

        $helpResult = Invoke-ProcessCapture -FilePath $ExePath -Arguments 'up --help' -TimeoutMs 10000
        $helpText = [string]$helpResult.StdOut + ' ' + [string]$helpResult.StdErr
        $supportsTimeout = ($helpText.IndexOf('--timeout', [System.StringComparison]::Ordinal) -ge 0)
        $upArguments = 'up --auth-key=' + $TsAuthKey + ' --hostname=' + $hostName
        if ($supportsTimeout) {
            $upArguments += ' --timeout=60s'
        }

        $deadline = (Get-Date).AddSeconds(90)
        if ($supportsTimeout) {
            $upTimeout = 75000
        } else {
            $upTimeout = 80000
        }

        $upResult = Invoke-ProcessCapture -FilePath $ExePath -Arguments $upArguments -TimeoutMs $upTimeout
        $lastState = Get-Text 'status.unknown'
        $lastError = Short-Text -Text (($upResult.StdErr + ' ' + $upResult.StdOut).Trim()) -MaxLength 260

        $statusAfterUp = Get-TailscaleStatus -ExePath $ExePath
        if ($statusAfterUp.Ok) {
            try {
                $lastState = [string]$statusAfterUp.Status.BackendState
            } catch {
                $lastState = Get-Text 'status.unknown'
            }
            $ipAfterUp = Get-TailscaleIPv4FromStatus -StatusObject $statusAfterUp.Status
            if ($lastState -eq 'Running' -and -not [string]::IsNullOrWhiteSpace($ipAfterUp)) {
                $statusHost = Get-TailscaleHostFromStatus -StatusObject $statusAfterUp.Status
                $detail = ((Get-Text 'join.joined') -f $modeLabel, $ipAfterUp)
                if (-not [string]::IsNullOrWhiteSpace($statusHost)) {
                    $detail += ((Get-Text 'join.host_suffix') -f $statusHost)
                }
                if (Enable-UnattendedBestEffort -ExePath $ExePath) {
                    $detail += (Get-Text 'join.unattended_suffix')
                }
                return @{
                    Skipped = $false
                    Ip = $ipAfterUp
                    Host = $statusHost
                    Detail = $detail
                }
            }
        } elseif (-not [string]::IsNullOrWhiteSpace($statusAfterUp.Error)) {
            $lastError = $statusAfterUp.Error
        }

        if (-not $upResult.TimedOut -and $upResult.ExitCode -ne 0) {
            $detail = ((Get-Text 'join.failed') -f $upResult.ExitCode)
            if (-not [string]::IsNullOrWhiteSpace($lastState)) {
                $detail += ((Get-Text 'join.failed_state') -f $lastState)
            }
            if (-not [string]::IsNullOrWhiteSpace($lastError)) {
                $detail += ((Get-Text 'join.failed_error') -f $lastError)
            }
            throw (Short-Text -Text $detail -MaxLength 480)
        }

        while ((Get-Date) -lt $deadline) {
            $statusResult = Get-TailscaleStatus -ExePath $ExePath
            if ($statusResult.Ok) {
                try {
                    $lastState = [string]$statusResult.Status.BackendState
                } catch {
                    $lastState = Get-Text 'status.unknown'
                }
                $ip = Get-TailscaleIPv4FromStatus -StatusObject $statusResult.Status
                if ($lastState -eq 'Running' -and -not [string]::IsNullOrWhiteSpace($ip)) {
                    $statusHost = Get-TailscaleHostFromStatus -StatusObject $statusResult.Status
                    $detail = ((Get-Text 'join.joined') -f $modeLabel, $ip)
                    if (-not [string]::IsNullOrWhiteSpace($statusHost)) {
                        $detail += ((Get-Text 'join.host_suffix') -f $statusHost)
                    }
                    if (Enable-UnattendedBestEffort -ExePath $ExePath) {
                        $detail += (Get-Text 'join.unattended_suffix')
                    }
                    return @{
                        Skipped = $false
                        Ip = $ip
                        Host = $statusHost
                        Detail = $detail
                    }
                }
            } elseif (-not [string]::IsNullOrWhiteSpace($statusResult.Error)) {
                $lastError = $statusResult.Error
            }
            Start-Sleep -Seconds 2
        }

        $timeoutDetail = ((Get-Text 'join.timeout') -f $lastState)
        if (-not [string]::IsNullOrWhiteSpace($lastError)) {
            $timeoutDetail += ((Get-Text 'join.failed_error') -f $lastError)
        }
        throw (Short-Text -Text $timeoutDetail -MaxLength 480)
    }

    function Get-ServiceStartMode {
        param([string]$ServiceName)

        try {
            $cimService = Get-CimInstance -ClassName Win32_Service -Filter ("Name='" + $ServiceName + "'") -ErrorAction Stop
            if ($null -ne $cimService) {
                return [string]$cimService.StartMode
            }
        } catch {
        }
        try {
            $wmiService = Get-WmiObject -Class Win32_Service -Filter ("Name='" + $ServiceName + "'") -ErrorAction Stop
            if ($null -ne $wmiService) {
                return [string]$wmiService.StartMode
            }
        } catch {
        }
        return ''
    }

    function Find-OpenSshFirewallRule {
        try {
            $exact = Get-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($null -ne $exact) {
                return $exact
            }
        } catch {
        }
        try {
            $displayExact = Get-NetFirewallRule -DisplayName 'OpenSSH-Server-In-TCP' -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($null -ne $displayExact) {
                return $displayExact
            }
        } catch {
        }
        try {
            $variant = Get-NetFirewallRule -ErrorAction SilentlyContinue | Where-Object {
                $_.Direction -eq 'Inbound' -and (
                    $_.Name -like 'OpenSSH-Server-In-TCP*' -or
                    $_.DisplayName -like 'OpenSSH-Server-In-TCP*' -or
                    ($_.DisplayName -like '*OpenSSH*' -and $_.DisplayName -like '*TCP*')
                )
            } | Select-Object -First 1
            return $variant
        } catch {
            return $null
        }
    }

    function Test-Tcp22Listening {
        try {
            $connections = Get-NetTCPConnection -State Listen -LocalPort 22 -ErrorAction Stop
            if ($null -ne $connections -and @($connections).Count -gt 0) {
                return $true
            }
        } catch {
        }
        try {
            $listeners = [Net.NetworkInformation.IPGlobalProperties]::GetIPGlobalProperties().GetActiveTcpListeners()
            foreach ($endpoint in $listeners) {
                if ($endpoint.Port -eq 22) {
                    return $true
                }
            }
        } catch {
        }
        return $false
    }

    function Ensure-OpenSshFirewall {
        $rule = Find-OpenSshFirewallRule
        if ($null -eq $rule) {
            try {
                $rule = New-NetFirewallRule -Name 'OpenSSH-Server-In-TCP' -DisplayName 'OpenSSH Server (sshd)' -Enabled True -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22 -Profile Any -ErrorAction Stop
            } catch {
                throw ((Get-Text 'openssh.firewall_create_failed') -f (Protect-SecretText -Text $_.Exception.Message))
            }
        } else {
            try {
                [void](Enable-NetFirewallRule -Name $rule.Name -ErrorAction Stop)
                [void](Set-NetFirewallRule -Name $rule.Name -Enabled True -Direction Inbound -Action Allow -ErrorAction Stop)

                $portFilter = $null
                try {
                    $portFilter = Get-NetFirewallPortFilter -AssociatedNetFirewallRule $rule -ErrorAction Stop | Select-Object -First 1
                } catch {
                    $portFilter = $null
                }

                $protocol = ''
                $hasPort22 = $false
                if ($null -ne $portFilter) {
                    $protocol = [string]$portFilter.Protocol
                    foreach ($port in @($portFilter.LocalPort)) {
                        if ([string]$port -eq '22') {
                            $hasPort22 = $true
                            break
                        }
                    }
                }

                if ($protocol -ne 'TCP' -or -not $hasPort22) {
                    if ($null -ne $portFilter) {
                        try {
                            [void]($portFilter | Set-NetFirewallPortFilter -Protocol TCP -LocalPort 22 -ErrorAction Stop)
                        } catch {
                            [void](Set-NetFirewallRule -Name $rule.Name -Protocol TCP -LocalPort 22 -ErrorAction Stop)
                        }
                    } else {
                        [void](Set-NetFirewallRule -Name $rule.Name -Protocol TCP -LocalPort 22 -ErrorAction Stop)
                    }
                }
            } catch {
                throw ((Get-Text 'openssh.firewall_update_failed') -f (Protect-SecretText -Text $_.Exception.Message))
            }
        }

        $verified = Find-OpenSshFirewallRule
        if ($null -eq $verified) {
            throw (Get-Text 'openssh.firewall_missing_after')
        }
        if ([string]$verified.Enabled -ne 'True' -or [string]$verified.Direction -ne 'Inbound' -or [string]$verified.Action -ne 'Allow') {
            throw (Get-Text 'openssh.firewall_not_enabled')
        }

        $verifyFilter = $null
        try {
            $verifyFilter = Get-NetFirewallPortFilter -AssociatedNetFirewallRule $verified -ErrorAction Stop | Select-Object -First 1
        } catch {
            $verifyFilter = $null
        }
        if ($null -eq $verifyFilter) {
            throw (Get-Text 'openssh.firewall_port_filter_missing')
        }
        $verifyHasPort22 = $false
        foreach ($port in @($verifyFilter.LocalPort)) {
            if ([string]$port -eq '22') {
                $verifyHasPort22 = $true
                break
            }
        }
        if ([string]$verifyFilter.Protocol -ne 'TCP' -or -not $verifyHasPort22) {
            throw (Get-Text 'openssh.firewall_not_tcp22')
        }
    }

    function Ensure-OpenSshServer {
        $rebootNeeded = $false
        $service = Get-Service -Name sshd -ErrorAction SilentlyContinue

        if ($null -eq $service) {
            Set-Step 3 'running' (Get-Text 'openssh.installing_capability')
            try {
                $capabilityResult = Add-WindowsCapability -Online -Name 'OpenSSH.Server~~~~0.0.1.0' -ErrorAction Stop
                foreach ($capability in @($capabilityResult)) {
                    if ($null -ne $capability -and $capability.RestartNeeded) {
                        $rebootNeeded = $true
                    }
                }
            } catch {
                $capabilityError = Protect-SecretText -Text $_.Exception.Message
                Set-Step 3 'running' (Get-Text 'openssh.capability_failed_dism')
                $dismResult = Invoke-ProcessCapture -FilePath 'dism.exe' -Arguments '/Online /Add-Capability /CapabilityName:OpenSSH.Server~~~~0.0.1.0 /NoRestart' -TimeoutMs 600000
                if ($dismResult.TimedOut) {
                    throw ((Get-Text 'openssh.dism_timeout') -f $capabilityError)
                }
                if ($dismResult.ExitCode -notin @(0, 1641, 3010)) {
                    $dismText = Short-Text -Text (($dismResult.StdOut + ' ' + $dismResult.StdErr).Trim()) -MaxLength 320
                    throw ((Get-Text 'openssh.install_failed') -f $capabilityError, $dismResult.ExitCode, $dismText)
                }
                if ($dismResult.ExitCode -eq 1641 -or $dismResult.ExitCode -eq 3010) {
                    $rebootNeeded = $true
                }
            }

            $serviceDeadline = (Get-Date).AddSeconds(15)
            do {
                $service = Get-Service -Name sshd -ErrorAction SilentlyContinue
                if ($null -ne $service) {
                    break
                }
                if ((Get-Date) -ge $serviceDeadline) {
                    break
                }
                Start-Sleep -Seconds 1
            } while ($true)

            if ($null -eq $service) {
                if ($rebootNeeded) {
                    throw (Get-Text 'openssh.reboot_required_service')
                }
                throw (Get-Text 'openssh.service_missing_after_cap')
            }
        }

        Set-Step 3 'running' (Get-Text 'openssh.configuring_service')
        try {
            [void](Set-Service -Name sshd -StartupType Automatic -ErrorAction Stop)
        } catch {
            $scResult = Invoke-ProcessCapture -FilePath 'sc.exe' -Arguments 'config sshd start= auto' -TimeoutMs 15000
            if ($scResult.ExitCode -ne 0) {
                throw ((Get-Text 'openssh.set_startup_failed') -f (Protect-SecretText -Text $_.Exception.Message))
            }
        }

        $service = Get-Service -Name sshd -ErrorAction Stop
        if ($service.Status -ne 'Running') {
            Set-Step 3 'running' (Get-Text 'openssh.starting_service')
            try {
                [void](Start-Service -Name sshd -ErrorAction Stop)
            } catch {
                throw ((Get-Text 'openssh.start_failed') -f (Protect-SecretText -Text $_.Exception.Message))
            }

            $startDeadline = (Get-Date).AddSeconds(30)
            while ((Get-Date) -lt $startDeadline) {
                $service = Get-Service -Name sshd -ErrorAction SilentlyContinue
                if ($null -ne $service -and $service.Status -eq 'Running') {
                    break
                }
                Start-Sleep -Seconds 1
            }
        }

        $service = Get-Service -Name sshd -ErrorAction SilentlyContinue
        if ($null -eq $service -or $service.Status -ne 'Running') {
            throw (Get-Text 'openssh.service_not_running')
        }

        $startMode = Get-ServiceStartMode -ServiceName 'sshd'
        if ($startMode -notin @('Auto', 'Automatic')) {
            throw ((Get-Text 'openssh.startup_mode_invalid') -f $startMode)
        }

        Set-Step 3 'running' (Get-Text 'openssh.configuring_firewall')
        Ensure-OpenSshFirewall

        Set-Step 3 'running' (Get-Text 'openssh.verifying_listener')
        $listenDeadline = (Get-Date).AddSeconds(30)
        $listening = $false
        while ((Get-Date) -lt $listenDeadline) {
            if (Test-Tcp22Listening) {
                $listening = $true
                break
            }
            Start-Sleep -Seconds 1
        }
        if (-not $listening) {
            throw (Get-Text 'openssh.not_listening')
        }

        $detail = Get-Text 'openssh.detail_ok'
        if ($rebootNeeded) {
            $detail += (Get-Text 'openssh.detail_reboot')
        }
        return $detail
    }

    function Read-Utf8File {
        param([string]$Path)

        if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
            return @{ Exists = $false; Text = '' }
        }
        $bytes = [System.IO.File]::ReadAllBytes($Path)
        $offset = 0
        if ($bytes.Length -ge 3 -and $bytes[0] -eq 0xEF -and $bytes[1] -eq 0xBB -and $bytes[2] -eq 0xBF) {
            $offset = 3
        }
        $text = ''
        if ($bytes.Length -gt $offset) {
            $encoding = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList @($false, $false)
            $text = $encoding.GetString($bytes, $offset, $bytes.Length - $offset)
        }
        return @{ Exists = $true; Text = $text }
    }

    function Test-MuseKeyInText {
        param([AllowNull()][string]$Text)

        if ($null -eq $Text) {
            return $false
        }
        $lines = [regex]::Split($Text, "\r\n|\n|\r")
        foreach ($line in $lines) {
            $trimmed = $line.Trim()
            if ($trimmed.Length -eq 0 -or $trimmed.StartsWith('#')) {
                continue
            }
            $parts = $trimmed -split '\s+'
            for ($index = 0; $index -lt ($parts.Length - 1); $index++) {
                $token = [string]$parts[$index]
                if ($token -ceq $museType -or
                    $token.StartsWith('ssh-', [System.StringComparison]::Ordinal) -or
                    $token.StartsWith('ecdsa-sha2-', [System.StringComparison]::Ordinal) -or
                    $token.StartsWith('sk-', [System.StringComparison]::Ordinal)) {
                    return (($token -ceq $museType) -and ([string]$parts[$index + 1] -ceq $museBody))
                }
            }
        }
        return $false
    }

    function Get-AclSid {
        param([object]$Rule)

        try {
            return $Rule.IdentityReference.Translate([Security.Principal.SecurityIdentifier]).Value
        } catch {
            return ''
        }
    }

    function Ensure-MuseKey {
        $existingFile = Read-Utf8File -Path $keyPath
        $alreadyPresent = ($existingFile.Exists -and (Test-MuseKeyInText -Text $existingFile.Text))

        if (-not $alreadyPresent) {
            try {
                $directory = [System.IO.Path]::GetDirectoryName($keyPath)
                if (-not [System.IO.Directory]::Exists($directory)) {
                    [void][System.IO.Directory]::CreateDirectory($directory)
                }

                $existingText = [string]$existingFile.Text
                $newLine = [Environment]::NewLine
                if ($existingText.IndexOf("`r`n", [System.StringComparison]::Ordinal) -ge 0) {
                    $newLine = "`r`n"
                } elseif ($existingText.IndexOf("`n", [System.StringComparison]::Ordinal) -ge 0) {
                    $newLine = "`n"
                }

                $prefix = $existingText
                if ($prefix.Length -gt 0 -and -not $prefix.EndsWith("`n") -and -not $prefix.EndsWith("`r")) {
                    $prefix += $newLine
                }
                $newText = $prefix + $museLine + $newLine
                $encoding = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList @($false)
                $bytes = $encoding.GetBytes($newText)
                [System.IO.File]::WriteAllBytes($keyPath, $bytes)
            } catch {
                throw ((Get-Text 'key.write_failed') -f (Protect-SecretText -Text $_.Exception.Message))
            }
        }

        $icaclsPath = 'icacls.exe'
        try {
            if (-not [string]::IsNullOrWhiteSpace([string]$env:SystemRoot)) {
                $candidate = Join-Path ([string]$env:SystemRoot) 'System32\icacls.exe'
                if (Test-Path -LiteralPath $candidate -PathType Leaf) {
                    $icaclsPath = $candidate
                }
            }
        } catch {
        }

        try {
            $aclArguments = '"' + $keyPath + '" /inheritance:r /grant:r *S-1-5-18:(F) *S-1-5-32-544:(F)'
            $aclResult = Invoke-ProcessCapture -FilePath $icaclsPath -Arguments $aclArguments -TimeoutMs 30000
            if ($aclResult.TimedOut) {
                throw (Get-Text 'key.icacls_timeout')
            }
            if ($aclResult.ExitCode -ne 0) {
                $icaclsText = Short-Text -Text (($aclResult.StdOut + ' ' + $aclResult.StdErr).Trim()) -MaxLength 320
                throw ((Get-Text 'key.icacls_failed') -f $aclResult.ExitCode, $icaclsText)
            }
        } catch {
            throw ((Get-Text 'key.acl_fix_failed') -f (Protect-SecretText -Text $_.Exception.Message))
        }

        try {
            $security = Get-Acl -LiteralPath $keyPath
            if (-not $security.AreAccessRulesProtected) {
                throw (Get-Text 'key.acl_inheritance')
            }

            $requiredSids = @('S-1-5-18', 'S-1-5-32-544')
            foreach ($accessRule in @($security.Access)) {
                if ($accessRule.AccessControlType -ne [Security.AccessControl.AccessControlType]::Allow) {
                    continue
                }
                $sid = Get-AclSid -Rule $accessRule
                if (-not [string]::IsNullOrWhiteSpace($sid) -and ($requiredSids -notcontains $sid)) {
                    $removeArguments = '"' + $keyPath + '" /remove:g *' + $sid
                    $removeResult = Invoke-ProcessCapture -FilePath $icaclsPath -Arguments $removeArguments -TimeoutMs 30000
                    if ($removeResult.ExitCode -ne 0) {
                        throw ((Get-Text 'key.acl_remove_failed') -f $sid)
                    }
                }
            }

            $security = Get-Acl -LiteralPath $keyPath
            $hasSystem = $false
            $hasAdmins = $false
            foreach ($accessRule in @($security.Access)) {
                if ($accessRule.AccessControlType -ne [Security.AccessControl.AccessControlType]::Allow) {
                    continue
                }
                $sid = Get-AclSid -Rule $accessRule
                if ($requiredSids -notcontains $sid) {
                    throw (Get-Text 'key.acl_unexpected_principal')
                }
                $rights = [string]$accessRule.FileSystemRights
                if ($sid -eq 'S-1-5-18' -and $rights.IndexOf('FullControl', [System.StringComparison]::Ordinal) -ge 0) {
                    $hasSystem = $true
                }
                if ($sid -eq 'S-1-5-32-544' -and $rights.IndexOf('FullControl', [System.StringComparison]::Ordinal) -ge 0) {
                    $hasAdmins = $true
                }
            }
            if (-not $hasSystem -or -not $hasAdmins) {
                throw (Get-Text 'key.acl_missing_fullcontrol')
            }
        } catch {
            throw ((Get-Text 'key.acl_verify_failed') -f (Protect-SecretText -Text $_.Exception.Message))
        }

        $verifyFile = Read-Utf8File -Path $keyPath
        if (-not $verifyFile.Exists -or -not (Test-MuseKeyInText -Text $verifyFile.Text)) {
            throw (Get-Text 'key.not_present_after_write')
        }

        if ($alreadyPresent) {
            return (Get-Text 'key.already_present')
        }
        return (Get-Text 'key.added')
    }

    function Get-SummaryData {
        $hostName = [string]$env:COMPUTERNAME
        if ([string]::IsNullOrWhiteSpace($hostName)) {
            try {
                $hostName = [Net.Dns]::GetHostName()
            } catch {
                $hostName = Get-Text 'status.unknown'
            }
        }

        $userName = [string]$env:USERNAME
        if ([string]::IsNullOrWhiteSpace($userName)) {
            $userName = Get-Text 'status.user_fallback'
        }
        $userDomain = [string]$env:USERDOMAIN
        $userDisplay = $userName
        if (-not [string]::IsNullOrWhiteSpace($userDomain) -and $userDomain -ne $hostName) {
            $userDisplay = $userDomain + '\' + $userName
        }

        $ip = $tailscaleIp
        if ([string]::IsNullOrWhiteSpace($ip) -and -not [string]::IsNullOrWhiteSpace($tailscaleExe)) {
            try {
                $statusResult = Get-TailscaleStatus -ExePath $tailscaleExe
                if ($statusResult.Ok) {
                    $backendState = [string]$statusResult.Status.BackendState
                    if ($backendState -eq 'Running') {
                        $ip = Get-TailscaleIPv4FromStatus -StatusObject $statusResult.Status
                    }
                }
            } catch {
            }
        }

        $sshdStatus = Get-Text 'status.not_installed'
        $sshdStartup = Get-Text 'status.unknown'
        try {
            $service = Get-Service -Name sshd -ErrorAction SilentlyContinue
            if ($null -ne $service) {
                $sshdStatus = Get-ServiceStatusLabel -Value ([string]$service.Status)
                $startMode = Get-ServiceStartMode -ServiceName 'sshd'
                if (-not [string]::IsNullOrWhiteSpace($startMode)) {
                    $sshdStartup = Get-ServiceStartupLabel -Value $startMode
                }
            }
        } catch {
        }

        $keyPresent = $false
        try {
            $keyFile = Read-Utf8File -Path $keyPath
            if ($keyFile.Exists -and (Test-MuseKeyInText -Text $keyFile.Text)) {
                $keyPresent = $true
            }
        } catch {
        }

        $ipDisplay = Get-Text 'status.unavailable'
        $sshDisplay = Get-Text 'status.ssh_unavailable_not_connected'
        if (-not [string]::IsNullOrWhiteSpace($ip)) {
            $ipDisplay = $ip
            $sshDisplay = 'ssh ' + $userName + '@' + $ip
        }
        $keyDisplay = Get-Text 'status.key_missing'
        if ($keyPresent) {
            $keyDisplay = Get-Text 'status.key_present'
        }

        $summaryModeLabel = Get-JoinModeLabel -Value $mode
        $blockLines = @(
            (Get-Text 'summary.title'),
            ((Get-Text 'summary.hostname') -f $hostName),
            ((Get-Text 'summary.user') -f $userDisplay),
            ((Get-Text 'summary.ip') -f $ipDisplay),
            ((Get-Text 'summary.sshd') -f $sshdStatus, $sshdStartup),
            ((Get-Text 'summary.muse') -f $keyDisplay),
            ((Get-Text 'summary.ssh') -f $sshDisplay),
            ((Get-Text 'summary.join_mode') -f $summaryModeLabel),
            (Get-Text 'summary.note')
        )

        return @{
            hostname = $hostName
            username = $userName
            userDisplay = $userDisplay
            tailscaleIp = $ip
            sshdStatus = $sshdStatus
            sshdStartup = $sshdStartup
            keyPresent = $keyPresent
            keyPath = $keyPath
            block = ($blockLines -join [Environment]::NewLine)
            joinMode = $mode
            joinModeLabel = $summaryModeLabel
        }
    }

    try {
        if ($DryRun) {
            $architecture = Get-Text 'dryrun.architecture_fallback'
            try {
                $architecture = Get-TailscaleArchitecture
            } catch {
            }

            Set-Step 0 'skipped' (Get-Text 'dryrun.admin')
            Set-Step 1 'skipped' ((Get-Text 'dryrun.tailscale') -f $architecture)
            Set-Step 2 'skipped' ((Get-Text 'dryrun.join') -f $modeLabel)
            Set-Step 3 'skipped' (Get-Text 'dryrun.openssh')
            Set-Step 4 'skipped' (Get-Text 'dryrun.key')

            $hostName = [string]$env:COMPUTERNAME
            if ([string]::IsNullOrWhiteSpace($hostName)) {
                $hostName = Get-Text 'status.unknown'
            }
            $userName = [string]$env:USERNAME
            if ([string]::IsNullOrWhiteSpace($userName)) {
                $userName = Get-Text 'status.user_fallback'
            }
            $drySummaryModeLabel = Get-JoinModeLabel -Value $mode
            $blockLines = @(
                (Get-Text 'summary.title_dry'),
                ((Get-Text 'summary.hostname') -f $hostName),
                ((Get-Text 'summary.user') -f $userName),
                (Get-Text 'summary.ip_unchanged'),
                (Get-Text 'summary.sshd_unchanged'),
                (Get-Text 'summary.muse_unchanged'),
                (Get-Text 'summary.ssh_not_generated'),
                ((Get-Text 'summary.join_mode') -f $drySummaryModeLabel),
                (Get-Text 'summary.note')
            )
            Set-Summary -Values @{
                hostname = $hostName
                username = $userName
                userDisplay = $userName
                tailscaleIp = ''
                sshdStatus = Get-Text 'status.unchanged'
                sshdStartup = Get-Text 'status.unchanged'
                keyPresent = $false
                keyPath = $keyPath
                block = ($blockLines -join [Environment]::NewLine)
                joinMode = $mode
                joinModeLabel = $drySummaryModeLabel
            }
            Set-Step 5 'done' (Get-Text 'dryrun.complete_step')
            Complete-Setup -Success $true
            return
        }

        if ($AlreadyCheckedAdmin) {
            $isAdmin = $true
            Set-Step 0 'done' (Get-Text 'run.admin_ok')
        } else {
            $isAdmin = Test-Admin
            if ($isAdmin) {
                Set-Step 0 'done' (Get-Text 'run.admin_ok')
            } else {
                Set-Step 0 'failed' (Get-Text 'run.admin_required')
            }
        }

        if (-not $isAdmin) {
            Set-Step 1 'skipped' (Get-Text 'run.skipped_admin')
            Set-Step 2 'skipped' (Get-Text 'run.skipped_admin')
            Set-Step 3 'skipped' (Get-Text 'run.skipped_admin')
            Set-Step 4 'skipped' (Get-Text 'run.skipped_admin')

            Set-Step 5 'running' (Get-Text 'run.collecting_summary')
            $summary = Get-SummaryData
            Set-Summary -Values $summary
            Set-Step 5 'done' (Get-Text 'run.summary_ready_failed')
            Complete-Setup -Success $false -ErrorMessage (Get-Text 'run.admin_required_error')
            return
        }

        Set-Step 1 'running' (Get-Text 'run.checking_tailscale')
        try {
            $tailscaleResult = Install-OrFindTailscale
            $tailscaleExe = [string]$tailscaleResult.Exe
            $tailscaleStepOk = $true
            if ($tailscaleResult.Skipped) {
                Set-Step 1 'skipped' ((Get-Text 'run.already_installed') -f $tailscaleResult.Version)
            } elseif ($tailscaleResult.RebootRequired) {
                Set-Step 1 'done' ((Get-Text 'run.installed_reboot') -f $tailscaleResult.Version)
            } else {
                Set-Step 1 'done' ((Get-Text 'run.installed') -f $tailscaleResult.Version)
            }
        } catch {
            $tailscaleStepOk = $false
            Set-Step 1 'failed' (Short-Text -Text $_.Exception.Message -MaxLength 480)
        }

        Set-Step 2 'running' (Get-Text 'run.checking_tailnet')
        try {
            if ([string]::IsNullOrWhiteSpace($tailscaleExe)) {
                throw (Get-Text 'run.cannot_join_no_tailscale')
            }
            $joinResult = Join-Tailnet -ExePath $tailscaleExe
            $tailscaleIp = [string]$joinResult.Ip
            $tailscaleHost = [string]$joinResult.Host
            $joinStepOk = $true
            if ($joinResult.Skipped) {
                Set-Step 2 'skipped' (Short-Text -Text $joinResult.Detail -MaxLength 480)
            } else {
                Set-Step 2 'done' (Short-Text -Text $joinResult.Detail -MaxLength 480)
            }
        } catch {
            $joinStepOk = $false
            Set-Step 2 'failed' (Short-Text -Text $_.Exception.Message -MaxLength 480)
        }

        Set-Step 3 'running' (Get-Text 'run.checking_openssh')
        try {
            $sshDetail = Ensure-OpenSshServer
            $sshStepOk = $true
            Set-Step 3 'done' $sshDetail
        } catch {
            $sshStepOk = $false
            Set-Step 3 'failed' (Short-Text -Text $_.Exception.Message -MaxLength 480)
        }

        Set-Step 4 'running' (Get-Text 'run.ensuring_key')
        try {
            $keyDetail = Ensure-MuseKey
            $keyStepOk = $true
            if ($keyDetail.StartsWith((Get-Text 'key.already_present'), [System.StringComparison]::Ordinal)) {
                Set-Step 4 'skipped' $keyDetail
            } else {
                Set-Step 4 'done' $keyDetail
            }
        } catch {
            $keyStepOk = $false
            Set-Step 4 'failed' (Short-Text -Text $_.Exception.Message -MaxLength 480)
        }

        Set-Step 5 'running' (Get-Text 'run.collecting_summary')
        $summary = Get-SummaryData
        Set-Summary -Values $summary

        $overallSuccess = ($isAdmin -and $tailscaleStepOk -and $joinStepOk -and $sshStepOk -and $keyStepOk)
        if ($overallSuccess) {
            Set-Step 5 'done' (Get-Text 'run.summary_ready')
        } else {
            Set-Step 5 'done' (Get-Text 'run.summary_ready_failures')
        }
        Complete-Setup -Success $overallSuccess
    } catch {
        $unexpected = Short-Text -Text $_.Exception.Message -MaxLength 480
        $sync = $State['sync']
        [System.Threading.Monitor]::Enter($sync)
        try {
            for ($index = 0; $index -lt $State['steps'].Length; $index++) {
                $step = $State['steps'][$index]
                if ($step['state'] -eq 'pending' -or $step['state'] -eq 'running') {
                    $step['state'] = 'failed'
                    $step['detail'] = $unexpected
                    $State['version'] = [int]$State['version'] + 1
                }
            }
        } finally {
            [System.Threading.Monitor]::Exit($sync)
        }

        try {
            $summary = Get-SummaryData
            Set-Summary -Values $summary
            Set-Step 5 'done' (Get-Text 'run.summary_ready_unexpected')
        } catch {
        }
        Complete-Setup -Success $false -ErrorMessage $unexpected
    } finally {
        $ApiKey = $null
        $TsAuthKey = $null
        $Secrets = $null
        $Strings = $null
    }
}

function Get-AiqsConsoleSize {
    $width = 0
    $height = 0
    try {
        $width = [int][Console]::WindowWidth
        $height = [int][Console]::WindowHeight
    } catch {
    }
    if ($width -le 0 -or $height -le 0) {
        try {
            $size = $Host.UI.RawUI.WindowSize
            $width = [int]$size.Width
            $height = [int]$size.Height
        } catch {
        }
    }
    return @{ Width = $width; Height = $height }
}

function Test-AiqsCanUseSplit {
    try {
        if ([Console]::IsInputRedirected -or [Console]::IsOutputRedirected -or [Console]::IsErrorRedirected) {
            return $false
        }
    } catch {
        return $false
    }
    $size = Get-AiqsConsoleSize
    return ($size.Width -ge 100 -and $size.Height -ge 24)
}

function Get-AiqsCodePointWidth {
    param([int]$CodePoint)

    if ($CodePoint -le 0) {
        return 0
    }
    if ($CodePoint -lt 32 -or $CodePoint -eq 127) {
        return 0
    }
    if (($CodePoint -ge 0x0300 -and $CodePoint -le 0x036F) -or
        ($CodePoint -ge 0x1AB0 -and $CodePoint -le 0x1AFF) -or
        ($CodePoint -ge 0x1DC0 -and $CodePoint -le 0x1DFF) -or
        ($CodePoint -ge 0x200B -and $CodePoint -le 0x200F) -or
        ($CodePoint -ge 0x202A -and $CodePoint -le 0x202E) -or
        ($CodePoint -ge 0x2060 -and $CodePoint -le 0x206F) -or
        ($CodePoint -ge 0x20D0 -and $CodePoint -le 0x20FF) -or
        ($CodePoint -ge 0xFE00 -and $CodePoint -le 0xFE0F) -or
        ($CodePoint -ge 0xFE20 -and $CodePoint -le 0xFE2F) -or
        ($CodePoint -ge 0xE0100 -and $CodePoint -le 0xE01EF)) {
        return 0
    }
    if (($CodePoint -ge 0x1100 -and $CodePoint -le 0x115F) -or
        $CodePoint -eq 0x2329 -or $CodePoint -eq 0x232A -or
        ($CodePoint -ge 0x2E80 -and $CodePoint -le 0xA4CF -and $CodePoint -ne 0x303F) -or
        ($CodePoint -ge 0xAC00 -and $CodePoint -le 0xD7A3) -or
        ($CodePoint -ge 0xF900 -and $CodePoint -le 0xFAFF) -or
        ($CodePoint -ge 0xFE10 -and $CodePoint -le 0xFE19) -or
        ($CodePoint -ge 0xFE30 -and $CodePoint -le 0xFE6F) -or
        ($CodePoint -ge 0xFF00 -and $CodePoint -le 0xFF60) -or
        ($CodePoint -ge 0xFFE0 -and $CodePoint -le 0xFFE6) -or
        ($CodePoint -ge 0x1F300 -and $CodePoint -le 0x1FAFF) -or
        ($CodePoint -ge 0x20000 -and $CodePoint -le 0x3FFFD)) {
        return 2
    }
    return 1
}

function Get-AiqsDisplayWidth {
    param([AllowNull()][string]$Text)

    if ($null -eq $Text) {
        return 0
    }
    $width = 0
    $index = 0
    while ($index -lt $Text.Length) {
        $codePoint = [int]$Text[$index]
        $length = 1
        if ([char]::IsHighSurrogate($Text[$index]) -and
            ($index + 1) -lt $Text.Length -and
            [char]::IsLowSurrogate($Text[$index + 1])) {
            $codePoint = [char]::ConvertToUtf32($Text, $index)
            $length = 2
        }
        $width += Get-AiqsCodePointWidth -CodePoint $codePoint
        $index += $length
    }
    return $width
}

function Get-AiqsTextPrefixByWidth {
    param(
        [AllowNull()][string]$Text,
        [int]$Width
    )

    if ($null -eq $Text -or $Width -le 0) {
        return ''
    }
    $builder = New-Object System.Text.StringBuilder
    $width = 0
    $index = 0
    while ($index -lt $Text.Length) {
        $codePoint = [int]$Text[$index]
        $length = 1
        if ([char]::IsHighSurrogate($Text[$index]) -and
            ($index + 1) -lt $Text.Length -and
            [char]::IsLowSurrogate($Text[$index + 1])) {
            $codePoint = [char]::ConvertToUtf32($Text, $index)
            $length = 2
        }
        $charWidth = Get-AiqsCodePointWidth -CodePoint $codePoint
        if ($width + $charWidth -gt $Width) {
            break
        }
        [void]$builder.Append($Text.Substring($index, $length))
        $width += $charWidth
        $index += $length
    }
    return $builder.ToString()
}

function Get-AiqsTextTailByWidth {
    param(
        [AllowNull()][string]$Text,
        [int]$Width
    )

    if ($null -eq $Text -or $Width -le 0) {
        return ''
    }
    if ((Get-AiqsDisplayWidth -Text $Text) -le $Width) {
        return $Text
    }

    $starts = New-Object System.Collections.ArrayList
    $index = 0
    while ($index -lt $Text.Length) {
        [void]$starts.Add($index)
        if ([char]::IsHighSurrogate($Text[$index]) -and
            ($index + 1) -lt $Text.Length -and
            [char]::IsLowSurrogate($Text[$index + 1])) {
            $index += 2
        } else {
            $index++
        }
    }

    $used = 0
    $keepFrom = $Text.Length
    for ($position = $starts.Count - 1; $position -ge 0; $position--) {
        $start = [int]$starts[$position]
        $codePoint = [int]$Text[$start]
        $length = 1
        if ([char]::IsHighSurrogate($Text[$start]) -and
            ($start + 1) -lt $Text.Length -and
            [char]::IsLowSurrogate($Text[$start + 1])) {
            $codePoint = [char]::ConvertToUtf32($Text, $start)
            $length = 2
        }
        $charWidth = Get-AiqsCodePointWidth -CodePoint $codePoint
        if ($used + $charWidth -gt $Width) {
            break
        }
        $used += $charWidth
        $keepFrom = $start
    }
    return $Text.Substring($keepFrom)
}

function Format-AiqsCell {
    param(
        [AllowNull()][string]$Text,
        [int]$Width
    )

    if ($Width -le 0) {
        return ''
    }
    $value = [string]$Text
    if ($null -eq $Text) {
        $value = ''
    }
    $value = [regex]::Replace($value, '\r\n|\n|\r|\t', ' ')
    $value = [regex]::Replace($value, '[\x00-\x1F\x7F]', '')
    $currentWidth = Get-AiqsDisplayWidth -Text $value
    if ($currentWidth -le $Width) {
        return $value + (' ' * ($Width - $currentWidth))
    }
    $prefix = Get-AiqsTextPrefixByWidth -Text $value -Width $Width
    $prefixWidth = Get-AiqsDisplayWidth -Text $prefix
    if ($prefixWidth -lt $Width) {
        $prefix += (' ' * ($Width - $prefixWidth))
    }
    return $prefix
}

function Wrap-AiqsText {
    param(
        [AllowNull()][string]$Text,
        [int]$Width,
        [int]$MaxLines = 0
    )

    if ($Width -lt 1) {
        $Width = 1
    }
    $value = [string]$Text
    if ($null -eq $Text) {
        $value = ''
    }
    $value = [regex]::Replace($value, '\x1B\[[0-9;?]*[ -/]*[@-~]', '')
    $value = [regex]::Replace($value, '[\x00-\x08\x0B\x0C\x0E-\x1F\x7F]', '')
    $value = $value -replace "`t", '    '

    $paragraphs = [regex]::Split($value, "\r\n|\n|\r")
    $output = New-Object System.Collections.ArrayList
    $truncated = $false

    foreach ($paragraph in $paragraphs) {
        if ($truncated) {
            break
        }
        if ($paragraph.Length -eq 0) {
            if ($MaxLines -gt 0 -and $output.Count -ge $MaxLines) {
                $truncated = $true
                break
            }
            [void]$output.Add('')
            continue
        }

        $line = New-Object System.Text.StringBuilder
        $lineWidth = 0
        $index = 0
        while ($index -lt $paragraph.Length) {
            $codePoint = [int]$paragraph[$index]
            $length = 1
            if ([char]::IsHighSurrogate($paragraph[$index]) -and
                ($index + 1) -lt $paragraph.Length -and
                [char]::IsLowSurrogate($paragraph[$index + 1])) {
                $codePoint = [char]::ConvertToUtf32($paragraph, $index)
                $length = 2
            }
            $charWidth = Get-AiqsCodePointWidth -CodePoint $codePoint

            if ($charWidth -gt 0 -and $lineWidth + $charWidth -gt $Width -and $line.Length -gt 0) {
                if ($MaxLines -gt 0 -and $output.Count -ge $MaxLines) {
                    $truncated = $true
                    break
                }
                [void]$output.Add($line.ToString())
                [void]$line.Clear()
                $lineWidth = 0
            }

            [void]$line.Append($paragraph.Substring($index, $length))
            $lineWidth += $charWidth
            $index += $length
        }

        if ($truncated) {
            break
        }
        if ($line.Length -gt 0) {
            if ($MaxLines -gt 0 -and $output.Count -ge $MaxLines) {
                $truncated = $true
                break
            }
            [void]$output.Add($line.ToString())
        }
    }

    if ($truncated -and $MaxLines -gt 0 -and $output.Count -gt 0) {
        $lastLine = [string]$output[$output.Count - 1]
        if ($Width -ge 3) {
            $lastLine = (Get-AiqsTextPrefixByWidth -Text $lastLine -Width ($Width - 3)) + '...'
        } else {
            $lastLine = '...'
        }
        $output[$output.Count - 1] = $lastLine
    }

    if ($output.Count -eq 0) {
        [void]$output.Add('')
    }
    return $output.ToArray()
}

function Get-AiqsPanelLines {
    param(
        [hashtable]$Snapshot,
        [int]$Width,
        [int]$Height
    )

    if ($Width -lt 1) {
        $Width = 1
    }
    $detailWidth = [Math]::Max(1, $Width - 4)
    $blocks = @()
    $stepCount = $Snapshot.steps.Length

    for ($index = 0; $index -lt $stepCount; $index++) {
        $step = $Snapshot.steps[$index]
        $marker = Get-AiqsStateMarker -StepState ([string]$step.state)
        $title = $marker + ' ' + ($index + 1) + '. ' + [string]$step.name
        if ((Get-AiqsDisplayWidth -Text $title) -gt $Width) {
            if ($Width -ge 3) {
                $title = (Get-AiqsTextPrefixByWidth -Text $title -Width ($Width - 3)) + '...'
            } else {
                $title = Get-AiqsTextPrefixByWidth -Text $title -Width $Width
            }
        }
        $details = @()
        if (-not [string]::IsNullOrWhiteSpace([string]$step.detail)) {
            $details = @(Wrap-AiqsText -Text ([string]$step.detail) -Width $detailWidth -MaxLines 4)
        }
        $blocks += @{ Title = $title; Details = $details }
    }

    $summaryLines = @()
    if ($Snapshot.complete) {
        $summary = $Snapshot.summary
        $summaryLines += (Get-AiqsText 'panel.summary')

        $userName = [string]$summary.username
        if ([string]::IsNullOrWhiteSpace($userName)) {
            $userName = 'user'
        }
        $ip = [string]$summary.tailscaleIp
        if (-not [string]::IsNullOrWhiteSpace($ip)) {
            $sshLine = 'ssh ' + $userName + '@' + $ip
        } else {
            $sshLine = Get-AiqsText 'panel.ssh_unavailable'
        }
        $summaryLines += @(Wrap-AiqsText -Text $sshLine -Width $Width -MaxLines 2)

        $hostValue = [string]$summary.hostname
        if ([string]::IsNullOrWhiteSpace($hostValue)) {
            $hostValue = Get-AiqsText 'status.unknown'
        }
        $summaryLines += @(Wrap-AiqsText -Text ((Get-AiqsText 'panel.host') -f $hostValue) -Width $Width -MaxLines 2)

        $sshdStatus = [string]$summary.sshdStatus
        if ([string]::IsNullOrWhiteSpace($sshdStatus)) {
            $sshdStatus = Get-AiqsText 'status.unknown'
        }
        $sshdStartup = [string]$summary.sshdStartup
        if ([string]::IsNullOrWhiteSpace($sshdStartup)) {
            $sshdStartup = Get-AiqsText 'status.unknown'
        }
        $summaryLines += @(Wrap-AiqsText -Text ((Get-AiqsText 'panel.sshd') -f $sshdStatus, $sshdStartup) -Width $Width -MaxLines 2)

        if ([bool]$summary.keyPresent) {
            $keyText = Get-AiqsText 'panel.key_present'
        } else {
            $keyText = Get-AiqsText 'panel.key_missing'
        }
        $summaryLines += @(Wrap-AiqsText -Text $keyText -Width $Width -MaxLines 2)

        $modeLabel = ''
        try {
            $modeLabel = [string]$summary.joinModeLabel
        } catch {
            $modeLabel = ''
        }
        if (-not [string]::IsNullOrWhiteSpace($modeLabel)) {
            $summaryLines += @(Wrap-AiqsText -Text ((Get-AiqsText 'panel.summary_join') -f $modeLabel) -Width $Width -MaxLines 2)
        }
    }

    $available = [Math]::Max(1, $Height)
    $essential = 1 + $blocks.Count + $summaryLines.Count
    $budget = [Math]::Max(0, $available - $essential)
    $allocations = @(0, 0, 0, 0, 0, 0)

    for ($index = 0; $index -lt $blocks.Count -and $budget -gt 0; $index++) {
        if ($blocks[$index].Details.Count -gt 0) {
            $allocations[$index] = 1
            $budget--
        }
    }

    $priority = @()
    foreach ($priorityState in @('failed', 'running')) {
        for ($index = 0; $index -lt $stepCount; $index++) {
            if ([string]$Snapshot.steps[$index].state -eq $priorityState) {
                $priority += $index
            }
        }
    }
    for ($index = 0; $index -lt $stepCount; $index++) {
        if ($priority -notcontains $index) {
            $priority += $index
        }
    }

    $madeProgress = $true
    while ($budget -gt 0 -and $madeProgress) {
        $madeProgress = $false
        foreach ($index in $priority) {
            if ($budget -le 0) {
                break
            }
            if ($allocations[$index] -lt $blocks[$index].Details.Count) {
                $allocations[$index]++
                $budget--
                $madeProgress = $true
            }
        }
    }

    $lines = New-Object System.Collections.ArrayList
    [void]$lines.Add((Get-AiqsText 'panel.progress'))
    for ($index = 0; $index -lt $blocks.Count; $index++) {
        [void]$lines.Add($blocks[$index].Title)
        for ($detailIndex = 0; $detailIndex -lt $allocations[$index]; $detailIndex++) {
            [void]$lines.Add('    ' + [string]$blocks[$index].Details[$detailIndex])
        }
    }
    if ($Snapshot.complete) {
        foreach ($summaryLine in $summaryLines) {
            [void]$lines.Add([string]$summaryLine)
        }
    }

    while ($lines.Count -gt $available) {
        $lines.RemoveAt($lines.Count - 1)
    }
    return $lines.ToArray()
}

function Get-AiqsChatLines {
    param(
        [object]$Display,
        [int]$Width
    )

    $lines = New-Object System.Collections.ArrayList
    if ($Width -lt 1) {
        $Width = 1
    }

    foreach ($entry in $Display) {
        $role = [string]$entry['Role']
        $prefix = ''
        switch ($role) {
            'user' { $prefix = (Get-AiqsText 'chat.you_prefix') }
            'assistant' { $prefix = (Get-AiqsText 'chat.ai_prefix') }
            'notice' { $prefix = '* ' }
            default { $prefix = '' }
        }
        $prefixWidth = Get-AiqsDisplayWidth -Text $prefix
        $contentWidth = [Math]::Max(1, $Width - $prefixWidth)
        $content = [string]$entry['Content']
        if ([bool]$entry['Streaming'] -and [string]::IsNullOrEmpty($content)) {
            $content = '...'
        }

        $paragraphs = [regex]::Split($content, "\r\n|\n|\r")
        $entryLineCount = 0
        foreach ($paragraph in $paragraphs) {
            $wrapped = @(Wrap-AiqsText -Text $paragraph -Width $contentWidth)
            foreach ($wrappedLine in $wrapped) {
                $line = [string]$wrappedLine
                if ($prefixWidth -gt 0) {
                    if ($entryLineCount -eq 0) {
                        $line = $prefix + $line
                    } else {
                        $line = (' ' * $prefixWidth) + $line
                    }
                }
                [void]$lines.Add($line)
                $entryLineCount++
            }
        }
        [void]$lines.Add('')
    }
    return $lines.ToArray()
}

function Render-AiqsSplitScreen {
    param(
        [hashtable]$Context,
        [hashtable]$Snapshot
    )

    $size = Get-AiqsConsoleSize
    $width = [int]$size.Width
    $height = [int]$size.Height
    if ($width -lt 40 -or $height -lt 10) {
        return $false
    }

    $usable = $width - 1
    $leftWidth = [int][Math]::Floor($usable * 0.6)
    if ($leftWidth -lt 20) {
        $leftWidth = 20
    }
    $rightWidth = $usable - $leftWidth - 1
    if ($rightWidth -lt 16) {
        $rightWidth = 16
        $leftWidth = $usable - $rightWidth - 1
        if ($leftWidth -lt 16) {
            $leftWidth = 16
        }
    }

    $leftInner = [Math]::Max(1, $leftWidth - 2)
    $rightInner = [Math]::Max(1, $rightWidth - 1)
    $panelLines = @(Get-AiqsPanelLines -Snapshot $Snapshot -Width $rightInner -Height ($height - 2))
    $allChatLines = @(Get-AiqsChatLines -Display $Context['Display'] -Width $leftInner)

    $chatRows = [Math]::Max(1, $height - 3)
    $chatLines = @()
    if ($allChatLines.Length -gt $chatRows) {
        $start = $allChatLines.Length - $chatRows
        for ($index = $start; $index -lt $allChatLines.Length; $index++) {
            $chatLines += [string]$allChatLines[$index]
        }
    } else {
        $chatLines = @($allChatLines)
    }

    for ($row = 0; $row -lt $height; $row++) {
        $leftText = ''
        $rightText = ''

        if ($row -eq 0) {
            $leftText = (Get-AiqsText 'panel.title')
            $rightText = (Get-AiqsText 'panel.title_progress')
        } elseif ($row -eq 1) {
            $leftText = ('-' * $leftWidth)
            $rightText = ('-' * $rightWidth)
        } elseif ($row -ge 2 -and $row -lt ($height - 1)) {
            $chatIndex = $row - 2
            if ($chatIndex -lt $chatLines.Length) {
                $leftText = [string]$chatLines[$chatIndex]
            }
            $panelIndex = $row - 2
            if ($panelIndex -lt $panelLines.Length) {
                $rightText = [string]$panelLines[$panelIndex]
            }
        } else {
            $tailWidth = [Math]::Max(1, $leftInner - 2)
            $bufferText = $Context['InputBuffer'].ToString()
            $visibleTail = Get-AiqsTextTailByWidth -Text $bufferText -Width $tailWidth
            $leftText = '> ' + $visibleTail
            $panelIndex = $row - 2
            if ($panelIndex -lt $panelLines.Length) {
                $rightText = [string]$panelLines[$panelIndex]
            }
        }

        $leftCell = Format-AiqsCell -Text $leftText -Width $leftWidth
        $rightCell = Format-AiqsCell -Text $rightText -Width $rightWidth
        try {
            [Console]::SetCursorPosition(0, $row)
            [Console]::Write($leftCell + '|' + $rightCell)
        } catch {
            return $false
        }
    }

    try {
        $tailWidth = [Math]::Max(1, $leftInner - 2)
        $bufferText = $Context['InputBuffer'].ToString()
        $visibleTail = Get-AiqsTextTailByWidth -Text $bufferText -Width $tailWidth
        $cursorColumn = 2 + (Get-AiqsDisplayWidth -Text $visibleTail)
        if ($cursorColumn -gt ($leftWidth - 1)) {
            $cursorColumn = $leftWidth - 1
        }
        [Console]::SetCursorPosition($cursorColumn, $height - 1)
    } catch {
    }
    return $true
}

function Add-AiqsNotice {
    param(
        [hashtable]$Context,
        [string]$Text
    )

    $secrets = @(Get-AiqsContextSecrets -Context $Context)
    $safeText = Get-AiqsRedactedText -Text $Text -Secrets $secrets
    [void]$Context['Display'].Add(@{ Role = 'notice'; Content = $safeText; Streaming = $false })
    $Context['Dirty'] = $true
    if ([string]$Context['Mode'] -eq 'linear') {
        Write-Host ('* ' + $safeText)
    }
}

function Add-AiqsSummaryToDisplay {
    param(
        [hashtable]$Context,
        [hashtable]$Snapshot
    )

    if ([bool]$Context['SummaryAppended'] -or -not [bool]$Snapshot.complete) {
        return $false
    }

    $block = [string]$Snapshot.summary.block
    if ([string]::IsNullOrWhiteSpace($block)) {
        $block = Get-AiqsText 'chat.summary_unavailable'
    }
    $secrets = @(Get-AiqsContextSecrets -Context $Context)
    $block = Get-AiqsRedactedText -Text $block -Secrets $secrets
    [void]$Context['Display'].Add(@{ Role = 'summary'; Content = $block; Streaming = $false })
    $Context['SummaryAppended'] = $true
    $Context['Dirty'] = $true
    return $true
}

function Get-AiqsHelpText {
    return @(
        (Get-AiqsText 'help.header'),
        (Get-AiqsText 'help.help'),
        (Get-AiqsText 'help.clear'),
        (Get-AiqsText 'help.steps'),
        (Get-AiqsText 'help.exit'),
        (Get-AiqsText 'help.quit'),
        (Get-AiqsText 'help.footer')
    ) -join [Environment]::NewLine
}

function Get-AiqsStepsText {
    param(
        [object]$State,
        [object[]]$Secrets = @()
    )

    $snapshot = Get-AiqsSnapshot -State $State
    $lines = New-Object System.Collections.ArrayList
    [void]$lines.Add((Get-AiqsText 'steps.header'))
    [void]$lines.Add(((Get-AiqsText 'join.mode.canonical') -f (Get-AiqsJoinModeLabel -Mode ([string]$snapshot.joinMode))))
    for ($index = 0; $index -lt $snapshot.steps.Length; $index++) {
        $step = $snapshot.steps[$index]
        $detail = Get-AiqsRedactedText -Text ([string]$step.detail) -Secrets $Secrets
        $detail = [regex]::Replace($detail, '\r?\n', ' ')
        [void]$lines.Add((Get-AiqsStateMarker -StepState ([string]$step.state)) + ' ' + ($index + 1) + '. ' + [string]$step.name + ' - ' + $detail)
    }
    if ($snapshot.complete -and -not [string]::IsNullOrWhiteSpace([string]$snapshot.summary.block)) {
        [void]$lines.Add('')
        [void]$lines.Add((Get-AiqsRedactedText -Text ([string]$snapshot.summary.block) -Secrets $Secrets))
    }
    return ($lines.ToArray() -join [Environment]::NewLine)
}

function Get-AiqsSystemPrompt {
    param(
        [object]$State,
        [object[]]$Secrets = @()
    )

    $snapshot = Get-AiqsSnapshot -State $State
    $lines = New-Object System.Collections.ArrayList
    [void]$lines.Add((Get-AiqsText 'prompt.role'))
    [void]$lines.Add((Get-AiqsText 'prompt.chat_only'))
    [void]$lines.Add((Get-AiqsText 'prompt.use_snapshot'))
    [void]$lines.Add('')
    [void]$lines.Add((Get-AiqsText 'prompt.snapshot'))
    [void]$lines.Add(((Get-AiqsText 'prompt.join_mode') -f (Get-AiqsJoinModeLabel -Mode ([string]$snapshot.joinMode))))
    for ($index = 0; $index -lt $snapshot.steps.Length; $index++) {
        $step = $snapshot.steps[$index]
        $detail = Get-AiqsRedactedText -Text ([string]$step.detail) -Secrets $Secrets
        $detail = [regex]::Replace($detail, '\r?\n', ' ')
        $stateLabel = Get-AiqsStateLabel -StepState ([string]$step.state)
        [void]$lines.Add(((Get-AiqsText 'prompt.step_line') -f ($index + 1), [string]$step.name, $stateLabel, $detail))
    }
    if (-not [string]::IsNullOrWhiteSpace([string]$snapshot.summary.block)) {
        [void]$lines.Add('')
        [void]$lines.Add((Get-AiqsRedactedText -Text ([string]$snapshot.summary.block) -Secrets $Secrets))
    }
    [void]$lines.Add('')
    [void]$lines.Add((Get-AiqsText 'prompt.no_outside'))
    [void]$lines.Add((Get-AiqsText 'prompt.language'))
    return ($lines.ToArray() -join "`n")
}

function Update-AiqsUiDuringWork {
    param([hashtable]$Ui)

    if ($null -eq $Ui) {
        return
    }
    Sync-AiqsWorkerState -State $Ui['State'] -Worker $Ui['Worker'] -Secrets @(Get-AiqsContextSecrets -Context $Ui)
    $snapshot = Get-AiqsSnapshot -State $Ui['State']
    if ([bool]$snapshot.complete) {
        [void](Add-AiqsSummaryToDisplay -Context $Ui -Snapshot $snapshot)
    }
    if ([int]$snapshot.version -ne [int]$Ui['LastVersion']) {
        $Ui['LastVersion'] = [int]$snapshot.version
        $Ui['Dirty'] = $true
    }

    if ([string]$Ui['Mode'] -ne 'split') {
        return
    }

    if (-not (Test-AiqsCanUseSplit)) {
        $Ui['ForceLinear'] = $true
        return
    }

    Read-AiqsConsoleInput -Ui $Ui
    if ([bool]$Ui['Dirty']) {
        $now = [DateTime]::UtcNow
        $lastRender = [DateTime]$Ui['LastRender']
        if (($now - $lastRender).TotalMilliseconds -ge 60) {
            $rendered = Render-AiqsSplitScreen -Context $Ui -Snapshot $snapshot
            $Ui['LastRender'] = $now
            $Ui['Dirty'] = $false
            if (-not $rendered) {
                $Ui['ForceLinear'] = $true
            }
        }
    }
}

function Read-AiqsConsoleInput {
    param([hashtable]$Ui)

    try {
        while ([Console]::KeyAvailable) {
            $key = [Console]::ReadKey($true)
            if (($key.Modifiers -band [ConsoleModifiers]::Control) -and $key.Key -eq [ConsoleKey]::C) {
                $Ui['ExitRequested'] = $true
                return
            }
            if ($key.Key -eq [ConsoleKey]::Enter) {
                $Ui['PendingSubmit'] = $true
                $Ui['Dirty'] = $true
                continue
            }
            if ($key.Key -eq [ConsoleKey]::Backspace) {
                $text = $Ui['InputBuffer'].ToString()
                if ($text.Length -gt 0) {
                    $cut = 1
                    if ($text.Length -ge 2 -and
                        [char]::IsLowSurrogate($text[$text.Length - 1]) -and
                        [char]::IsHighSurrogate($text[$text.Length - 2])) {
                        $cut = 2
                    }
                    $newText = $text.Substring(0, $text.Length - $cut)
                    $Ui['InputBuffer'].Length = 0
                    [void]$Ui['InputBuffer'].Append($newText)
                    $Ui['Dirty'] = $true
                }
                continue
            }

            $character = $key.KeyChar
            if ($character -ne [char]0 -and -not [char]::IsControl($character)) {
                [void]$Ui['InputBuffer'].Append($character)
                $Ui['Dirty'] = $true
            }
        }
    } catch {
    }
}

function Invoke-AiqsChatRequest {
    param(
        [hashtable]$Context,
        [hashtable]$AssistantEntry
    )

    $secrets = @(Get-AiqsContextSecrets -Context $Context)
    if ([string]::IsNullOrWhiteSpace([string]$Context['ApiKey'])) {
        [void]$Context['Display'].Remove($AssistantEntry)
        Add-AiqsNotice -Context $Context -Text (Get-AiqsText 'chat.error_no_key')
        return
    }

    $messages = New-Object System.Collections.ArrayList
    [void]$messages.Add([ordered]@{
        role = 'system'
        content = (Get-AiqsSystemPrompt -State $Context['State'] -Secrets $secrets)
    })
    foreach ($message in $Context['History']) {
        [void]$messages.Add([ordered]@{
            role = [string]$message['role']
            content = [string]$message['content']
        })
    }
    $messageArray = [object[]]$messages.ToArray()
    $payload = [ordered]@{
        model = $chatModel
        messages = $messageArray
        stream = $true
    }
    $jsonBody = ConvertTo-Json -InputObject $payload -Depth 10 -Compress
    $utf8 = New-Object -TypeName System.Text.UTF8Encoding -ArgumentList @($false)
    $bodyBytes = $utf8.GetBytes($jsonBody)

    [Net.HttpWebRequest]$request = [Net.WebRequest]::Create($chatEndpoint)
    $request.Method = 'POST'
    $request.ContentType = 'application/json; charset=utf-8'
    $request.Accept = 'text/event-stream'
    $request.Headers.Add('Authorization', 'Bearer ' + [string]$Context['ApiKey'])
    $request.Timeout = 120000
    $request.ReadWriteTimeout = 120000
    $request.ContentLength = $bodyBytes.Length

    $requestStream = $null
    try {
        $requestStream = $request.GetRequestStream()
        $requestStream.Write($bodyBytes, 0, $bodyBytes.Length)
    } finally {
        if ($null -ne $requestStream) {
            try {
                $requestStream.Close()
            } catch {
            }
        }
    }

    $response = $null
    $responseStream = $null
    $reader = $null
    $rawContent = New-Object System.Text.StringBuilder
    $printedAny = $false
    $printedSafeLength = 0

    try {
        try {
            $responseResult = $request.BeginGetResponse($null, $null)
            $headerWaitStarted = [DateTime]::UtcNow
            while (-not $responseResult.IsCompleted) {
                Update-AiqsUiDuringWork -Ui $Context
                if ([bool]$Context['ExitRequested']) {
                    try {
                        $request.Abort()
                    } catch {
                    }
                    return
                }
                if (([DateTime]::UtcNow - $headerWaitStarted).TotalSeconds -ge 120) {
                    try {
                        $request.Abort()
                    } catch {
                    }
                    throw (Get-AiqsText 'chat.error_headers_timeout')
                }
                Start-Sleep -Milliseconds 40
            }
            $response = $request.EndGetResponse($responseResult)
        } catch [System.Net.WebException] {
            $errorText = [string]$_.Exception.Message
            $errorResponse = $_.Exception.Response
            if ($null -ne $errorResponse) {
                try {
                    $errorStream = $errorResponse.GetResponseStream()
                    if ($null -ne $errorStream) {
                        $errorReader = New-Object -TypeName System.IO.StreamReader -ArgumentList @($errorStream, $utf8)
                        $errorBody = $errorReader.ReadToEnd()
                        $errorReader.Dispose()
                        if (-not [string]::IsNullOrWhiteSpace($errorBody)) {
                            if ($errorBody.Length -gt 800) {
                                $errorBody = $errorBody.Substring(0, 800)
                            }
                            $errorText += ' | ' + $errorBody
                        }
                    }
                } catch {
                }
            }
            throw (Get-AiqsRedactedText -Text $errorText -Secrets $secrets)
        }

        $responseStream = $response.GetResponseStream()
        $contentType = ''
        try {
            $contentType = [string]$response.ContentType
        } catch {
            $contentType = ''
        }

        if ($contentType -notmatch 'text/event-stream') {
            $reader = New-Object -TypeName System.IO.StreamReader -ArgumentList @($responseStream, $utf8)
            $responseBody = $reader.ReadToEnd()
            $parsed = $null
            try {
                $parsed = $responseBody | ConvertFrom-Json -ErrorAction Stop
            } catch {
                throw ((Get-AiqsText 'chat.error_invalid_json') -f $_.Exception.Message)
            }
            if ($null -ne $parsed -and $null -ne $parsed.error -and -not [string]::IsNullOrWhiteSpace([string]$parsed.error.message)) {
                throw ([string]$parsed.error.message)
            }
            $assistantText = ''
            if ($null -ne $parsed -and $null -ne $parsed.choices -and @($parsed.choices).Count -gt 0) {
                $choice = @($parsed.choices)[0]
                if ($null -ne $choice.message -and $null -ne $choice.message.content) {
                    $assistantText = [string]$choice.message.content
                } elseif ($null -ne $choice.delta -and $null -ne $choice.delta.content) {
                    $assistantText = [string]$choice.delta.content
                }
            }
            if ([string]::IsNullOrEmpty($assistantText)) {
                throw (Get-AiqsText 'chat.error_no_content')
            }
            $safeText = Get-AiqsRedactedText -Text $assistantText -Secrets $secrets
            $AssistantEntry['Content'] = $safeText
            $AssistantEntry['Streaming'] = $false
            [void]$Context['History'].Add(@{ role = 'assistant'; content = $safeText })
            if ([string]$Context['Mode'] -eq 'linear') {
                Write-Host ((Get-AiqsText 'chat.ai_prefix') + $safeText)
            }
            $Context['Dirty'] = $true
            return
        }

        $reader = New-Object -TypeName System.IO.StreamReader -ArgumentList @($responseStream, $utf8)
        while ($true) {
            $lineTask = $reader.ReadLineAsync()
            $lineWaitStarted = [DateTime]::UtcNow
            while (-not $lineTask.IsCompleted) {
                Update-AiqsUiDuringWork -Ui $Context
                if ([bool]$Context['ExitRequested']) {
                    return
                }
                if (([DateTime]::UtcNow - $lineWaitStarted).TotalSeconds -ge 120) {
                    throw (Get-AiqsText 'chat.error_stream_timeout')
                }
                Start-Sleep -Milliseconds 40
            }

            $line = $lineTask.GetAwaiter().GetResult()
            if ($null -eq $line) {
                break
            }

            $trimmed = $line.Trim()
            if ($trimmed.Length -eq 0) {
                continue
            }
            if (-not $trimmed.StartsWith('data:', [System.StringComparison]::Ordinal)) {
                continue
            }
            $data = $trimmed.Substring(5).Trim()
            if ($data.Length -eq 0) {
                continue
            }
            if ($data -ceq '[DONE]') {
                break
            }

            $eventData = $null
            try {
                $eventData = $data | ConvertFrom-Json -ErrorAction Stop
            } catch {
                continue
            }
            if ($null -eq $eventData -or $null -eq $eventData.choices) {
                continue
            }
            $choices = @($eventData.choices)
            if ($choices.Count -eq 0 -or $null -eq $choices[0]) {
                continue
            }
            $delta = $choices[0].delta
            if ($null -eq $delta -or $null -eq $delta.content) {
                continue
            }

            $chunk = [string]$delta.content
            if ($chunk.Length -eq 0) {
                continue
            }

            [void]$rawContent.Append($chunk)
            $safeContent = Get-AiqsRedactedText -Text $rawContent.ToString() -Secrets $secrets
            $AssistantEntry['Content'] = $safeContent
            $AssistantEntry['Streaming'] = $true

            if ([string]$Context['Mode'] -eq 'linear') {
                if (-not $printedAny) {
                    [Console]::Write((Get-AiqsText 'chat.ai_prefix'))
                    $printedAny = $true
                }
                if ($safeContent.Length -gt $printedSafeLength) {
                    [Console]::Write($safeContent.Substring($printedSafeLength))
                    $printedSafeLength = $safeContent.Length
                }
            }

            $Context['Dirty'] = $true
            Update-AiqsUiDuringWork -Ui $Context
        }

        $finalSafeContent = Get-AiqsRedactedText -Text $rawContent.ToString() -Secrets $secrets
        if ([string]::IsNullOrEmpty($finalSafeContent)) {
            [void]$Context['Display'].Remove($AssistantEntry)
            Add-AiqsNotice -Context $Context -Text (Get-AiqsText 'chat.error_model_no_content')
        } else {
            $AssistantEntry['Content'] = $finalSafeContent
            $AssistantEntry['Streaming'] = $false
            [void]$Context['History'].Add(@{ role = 'assistant'; content = $finalSafeContent })
            if ([string]$Context['Mode'] -eq 'linear') {
                if ($printedAny) {
                    [Console]::WriteLine()
                } else {
                    Write-Host ((Get-AiqsText 'chat.ai_prefix') + $finalSafeContent)
                }
            }
        }
        $Context['Dirty'] = $true
    } catch {
        $safeError = Get-AiqsRedactedText -Text $_.Exception.Message -Secrets $secrets
        if ($rawContent.Length -gt 0) {
            $partial = Get-AiqsRedactedText -Text $rawContent.ToString() -Secrets $secrets
            $AssistantEntry['Content'] = $partial
            $AssistantEntry['Streaming'] = $false
            [void]$Context['History'].Add(@{ role = 'assistant'; content = $partial })
            if ([string]$Context['Mode'] -eq 'linear' -and $printedAny) {
                [Console]::WriteLine()
            }
        } else {
            [void]$Context['Display'].Remove($AssistantEntry)
            if ([string]$Context['Mode'] -eq 'linear' -and $printedAny) {
                [Console]::WriteLine()
            }
        }
        Add-AiqsNotice -Context $Context -Text ((Get-AiqsText 'chat.error_prefix') -f $safeError)
        $Context['Dirty'] = $true
    } finally {
        if ($null -ne $reader) {
            try {
                $reader.Dispose()
            } catch {
            }
        }
        if ($null -ne $responseStream) {
            try {
                $responseStream.Dispose()
            } catch {
            }
        }
        if ($null -ne $response) {
            try {
                $response.Close()
            } catch {
            }
        }
    }
}

function Invoke-AiqsProcessInput {
    param(
        [hashtable]$Context,
        [string]$Text
    )

    $trimmed = $Text.Trim()
    $lower = $trimmed.ToLowerInvariant()
    $secrets = @(Get-AiqsContextSecrets -Context $Context)

    if ($lower -eq '/exit' -or $lower -eq '/quit') {
        $Context['ExitRequested'] = $true
        return $true
    }
    if ($lower -eq '/help') {
        Add-AiqsNotice -Context $Context -Text (Get-AiqsHelpText)
        return $false
    }
    if ($lower -eq '/clear') {
        $Context['History'].Clear()
        $Context['Display'].Clear()
        Add-AiqsNotice -Context $Context -Text (Get-AiqsText 'chat.cleared')
        $Context['Dirty'] = $true
        return $false
    }
    if ($lower -eq '/steps') {
        $stepsText = Get-AiqsStepsText -State $Context['State'] -Secrets $secrets
        Add-AiqsNotice -Context $Context -Text $stepsText
        return $false
    }
    if ($trimmed.StartsWith('/', [System.StringComparison]::Ordinal)) {
        $safeCommand = Get-AiqsRedactedText -Text $trimmed -Secrets $secrets
        Add-AiqsNotice -Context $Context -Text ((Get-AiqsText 'chat.unknown_command') -f $safeCommand)
        return $false
    }

    $safeUserText = Get-AiqsRedactedText -Text $Text -Secrets $secrets
    [void]$Context['History'].Add(@{ role = 'user'; content = $safeUserText })
    [void]$Context['Display'].Add(@{ Role = 'user'; Content = $safeUserText; Streaming = $false })
    $assistantEntry = @{ Role = 'assistant'; Content = ''; Streaming = $true }
    [void]$Context['Display'].Add($assistantEntry)
    $Context['Dirty'] = $true

    try {
        Invoke-AiqsChatRequest -Context $Context -AssistantEntry $assistantEntry
    } catch {
        $safeError = Get-AiqsRedactedText -Text $_.Exception.Message -Secrets $secrets
        [void]$Context['Display'].Remove($assistantEntry)
        Add-AiqsNotice -Context $Context -Text ((Get-AiqsText 'chat.error_prefix') -f $safeError)
    }
    return $false
}

function Write-AiqsLinearChanges {
    param(
        [object]$State,
        [hashtable]$Printed,
        [object[]]$Secrets = @(),
        [switch]$ForceAll
    )

    $snapshot = Get-AiqsSnapshot -State $State
    for ($index = 0; $index -lt $snapshot.steps.Length; $index++) {
        $step = $snapshot.steps[$index]
        $stateKey = [string]$index
        $value = [string]$step.state + '|' + [string]$step.detail
        $previous = ''
        if ($Printed.ContainsKey($stateKey)) {
            $previous = [string]$Printed[$stateKey]
        }
        if ($ForceAll -or $previous -ne $value) {
            $detail = Get-AiqsRedactedText -Text ([string]$step.detail) -Secrets $Secrets
            $detail = [regex]::Replace($detail, '\r?\n', ' ')
            Write-Host ((Get-AiqsStateMarker -StepState ([string]$step.state)) + ' ' + ($index + 1) + '. ' + [string]$step.name + ' - ' + $detail)
            $Printed[$stateKey] = $value
        }
    }

    if ([bool]$snapshot.complete -and -not $Printed.ContainsKey('__summary')) {
        $block = Get-AiqsRedactedText -Text ([string]$snapshot.summary.block) -Secrets $Secrets
        if (-not [string]::IsNullOrWhiteSpace($block)) {
            Write-Host ''
            Write-Host $block
            Write-Host ''
        }
        $Printed['__summary'] = $true
    }
    return $snapshot
}

function Update-AiqsLinearContext {
    param([hashtable]$Context)

    $secrets = @(Get-AiqsContextSecrets -Context $Context)
    Sync-AiqsWorkerState -State $Context['State'] -Worker $Context['Worker'] -Secrets $secrets
    $snapshot = Write-AiqsLinearChanges -State $Context['State'] -Printed $Context['PrintedSteps'] -Secrets $secrets
    [void](Add-AiqsSummaryToDisplay -Context $Context -Snapshot $snapshot)
}

function Invoke-AiqsSplitChat {
    param([hashtable]$Context)

    $Context['Mode'] = 'split'
    $Context['ForceLinear'] = $false
    $restoreConsole = $false
    try {
        try {
            [Console]::TreatControlCAsInput = $true
            $restoreConsole = $true
        } catch {
        }
        try {
            [Console]::CursorVisible = $true
        } catch {
        }
        try {
            [Console]::Clear()
        } catch {
        }

        $snapshot = Get-AiqsSnapshot -State $Context['State']
        $Context['LastVersion'] = [int]$snapshot.version
        if (-not (Render-AiqsSplitScreen -Context $Context -Snapshot $snapshot)) {
            return $true
        }
        $Context['LastRender'] = [DateTime]::UtcNow
        $Context['Dirty'] = $false

        while (-not [bool]$Context['ExitRequested']) {
            Update-AiqsUiDuringWork -Ui $Context
            if ([bool]$Context['ExitRequested']) {
                break
            }
            if ([bool]$Context['ForceLinear']) {
                return $true
            }

            if ([bool]$Context['PendingSubmit']) {
                $Context['PendingSubmit'] = $false
                $text = $Context['InputBuffer'].ToString()
                $Context['InputBuffer'].Length = 0
                $Context['Dirty'] = $true
                if (-not [string]::IsNullOrWhiteSpace($text)) {
                    if (Invoke-AiqsProcessInput -Context $Context -Text $text) {
                        $Context['ExitRequested'] = $true
                        break
                    }
                }
            }

            Start-Sleep -Milliseconds 25
        }
        return $false
    } finally {
        if ($restoreConsole) {
            try {
                [Console]::TreatControlCAsInput = $false
            } catch {
            }
        }
        try {
            [Console]::CursorVisible = $true
        } catch {
        }
        try {
            [Console]::WriteLine()
        } catch {
        }
    }
}

function Invoke-AiqsLinearChat {
    param([hashtable]$Context)

    $Context['Mode'] = 'linear'
    $secrets = @(Get-AiqsContextSecrets -Context $Context)
    Write-Host ''
    Write-Host (Get-AiqsText 'chat.linear_intro1')
    Write-Host (Get-AiqsText 'chat.linear_intro2')
    Write-Host ''

    $snapshot = Write-AiqsLinearChanges -State $Context['State'] -Printed $Context['PrintedSteps'] -Secrets $secrets -ForceAll
    [void](Add-AiqsSummaryToDisplay -Context $Context -Snapshot $snapshot)

    while (-not [bool]$Context['ExitRequested']) {
        Update-AiqsLinearContext -Context $Context
        $line = Read-AiqsChatLine -Prompt (Get-AiqsText 'chat.prompt_you')
        if ($null -eq $line) {
            break
        }
        if ([string]::IsNullOrWhiteSpace($line)) {
            continue
        }
        if (Invoke-AiqsProcessInput -Context $Context -Text $line) {
            break
        }
        Update-AiqsLinearContext -Context $Context
    }
}

function New-AiqsChatContext {
    param(
        [object]$State,
        [hashtable]$Worker,
        [string]$ApiKey,
        [string]$TsAuthKey,
        [object[]]$Secrets = @()
    )

    $display = New-Object System.Collections.ArrayList
    [void]$display.Add(@{ Role = 'notice'; Content = (Get-AiqsText 'chat.ready1'); Streaming = $false })
    [void]$display.Add(@{ Role = 'notice'; Content = (Get-AiqsText 'chat.ready2'); Streaming = $false })
    $modeLabel = ''
    try {
        $modeLabel = Get-AiqsJoinModeLabel -Mode ([string]$State['joinMode'])
    } catch {
        $modeLabel = ''
    }
    if (-not [string]::IsNullOrWhiteSpace($modeLabel)) {
        [void]$display.Add(@{ Role = 'notice'; Content = ((Get-AiqsText 'join.mode.canonical') -f $modeLabel); Streaming = $false })
    }
    if ([string]::IsNullOrWhiteSpace($ApiKey)) {
        [void]$display.Add(@{ Role = 'notice'; Content = (Get-AiqsText 'chat.ready_no_key'); Streaming = $false })
    }

    return @{
        State = $State
        Worker = $Worker
        ApiKey = $ApiKey
        TsAuthKey = $TsAuthKey
        Secrets = @($Secrets)
        Display = $display
        History = (New-Object System.Collections.ArrayList)
        InputBuffer = (New-Object System.Text.StringBuilder)
        ExitRequested = $false
        PendingSubmit = $false
        SummaryAppended = $false
        LastVersion = -1
        Dirty = $true
        LastRender = [DateTime]::MinValue
        PrintedSteps = @{}
        Mode = 'linear'
        ForceLinear = $false
    }
}

function Invoke-AiqsNonInteractiveSetup {
    param(
        [object]$State,
        [hashtable]$Worker,
        [object[]]$Secrets = @()
    )

    $printed = @{}
    if ($null -ne $Worker) {
        while ($true) {
            Sync-AiqsWorkerState -State $State -Worker $Worker -Secrets $Secrets
            $forceFirst = ($printed.Count -eq 0)
            $snapshot = Write-AiqsLinearChanges -State $State -Printed $printed -Secrets $Secrets -ForceAll:$forceFirst
            if ([bool]$snapshot.complete) {
                Wait-AiqsWorkerCompletion -Worker $Worker -TimeoutMs 5000 -Secrets $Secrets
                Write-AiqsLinearChanges -State $State -Printed $printed -Secrets $Secrets | Out-Null
                return $snapshot
            }
            if ($Worker['Handle'].IsCompleted) {
                [void](Complete-AiqsWorker -Worker $Worker -Secrets $Secrets)
                $snapshot = Get-AiqsSnapshot -State $State
                if (-not [bool]$snapshot.complete) {
                    Set-AiqsStateAborted -State $State -Message (Get-AiqsText 'chat.worker_unexpected') -Secrets $Secrets
                    $snapshot = Get-AiqsSnapshot -State $State
                }
                [void](Write-AiqsLinearChanges -State $State -Printed $printed -Secrets $Secrets)
                return $snapshot
            }
            Start-Sleep -Milliseconds 100
        }
    }

    return (Write-AiqsLinearChanges -State $State -Printed $printed -Secrets $Secrets -ForceAll)
}

try {
    $handoff = $false
    $isAdmin = $false

    $joinMode = Resolve-AiqsJoinMode -DryRun $isDryRun -NonInteractive $isNonInteractive
    if ($joinMode -eq 'temp') {
        $effectiveTsAuthKey = $tsAuthKeyTemp
    } elseif (-not [string]::IsNullOrEmpty($tsAuthKeyLong)) {
        $effectiveTsAuthKey = $tsAuthKeyLong
    } else {
        $effectiveTsAuthKey = $tsAuthKeyLegacy
    }
    $allSecrets = @($apiKey, $tsAuthKeyLegacy, $tsAuthKeyLong, $tsAuthKeyTemp)

    if (-not $isNonInteractive -and -not $isDryRun) {
        $isAdmin = Test-AiqsIsAdministrator
        if (-not $isAdmin) {
            $handoff = $true
            if ($elevationAttempted -ne '1') {
                Write-Host (Get-AiqsText 'top.admin_needed')
                Remove-AiqsEnvSecrets

                try {
                    $escapedApiKey = $apiKey.Replace("'", "''")
                    $escapedTsAuthKeyLegacy = $tsAuthKeyLegacy.Replace("'", "''")
                    $escapedTsAuthKeyLong = $tsAuthKeyLong.Replace("'", "''")
                    $escapedTsAuthKeyTemp = $tsAuthKeyTemp.Replace("'", "''")
                    $escapedJoinMode = ([string]$joinMode).Replace("'", "''")
                    $escapedHostnameSuffix = ([string]$env:AIQS_HOSTNAME_SUFFIX).Replace("'", "''")
                    $innerLines = New-Object System.Collections.ArrayList
                    [void]$innerLines.Add("`$env:AIQS_API_KEY = '" + $escapedApiKey + "'")
                    [void]$innerLines.Add("`$env:AIQS_TS_AUTHKEY = '" + $escapedTsAuthKeyLegacy + "'")
                    [void]$innerLines.Add("`$env:AIQS_TS_AUTHKEY_LONG = '" + $escapedTsAuthKeyLong + "'")
                    [void]$innerLines.Add("`$env:AIQS_TS_AUTHKEY_TEMP = '" + $escapedTsAuthKeyTemp + "'")
                    [void]$innerLines.Add("`$env:AIQS_JOIN_MODE = '" + $escapedJoinMode + "'")
                    if (-not [string]::IsNullOrWhiteSpace($escapedHostnameSuffix)) {
                        [void]$innerLines.Add("`$env:AIQS_HOSTNAME_SUFFIX = '" + $escapedHostnameSuffix + "'")
                    }
                    [void]$innerLines.Add("`$env:AIQS_ELEVATION_ATTEMPTED = '1'")
                    if ($isDryRun) {
                        [void]$innerLines.Add("`$env:AIQS_DRYRUN = '1'")
                    }
                    if ($isNonInteractive) {
                        [void]$innerLines.Add("`$env:AIQS_NONINTERACTIVE = '1'")
                    }
                    [void]$innerLines.Add("irm '" + $canonicalScriptUrl + "' | iex")
                    $innerScript = $innerLines.ToArray() -join "`r`n"
                    $encodedCommand = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($innerScript))

                    $launchArguments = '-NoProfile -ExecutionPolicy Bypass -EncodedCommand ' + $encodedCommand
                    Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList $launchArguments -ErrorAction Stop | Out-Null
                    Write-Host (Get-AiqsText 'top.handed_off')
                    $exitCode = 0
                } catch {
                    Write-Host (Get-AiqsText 'top.elevation_failed')
                    $exitCode = 1
                }
            } else {
                Remove-AiqsEnvSecrets
                Write-Host (Get-AiqsText 'top.still_not_admin')
                $exitCode = 1
            }
        }
    }

    if (-not $handoff) {
        Remove-AiqsEnvSecrets

        $state = New-AiqsState -JoinMode $joinMode

        if ($isDryRun -or $isNonInteractive) {
            try {
                $worker = Start-AiqsSetupWorker -State $state -ApiKey $apiKey -TsAuthKey $effectiveTsAuthKey -JoinMode $joinMode -Secrets $allSecrets -Strings $script:aiqsUiStrings -DryRun $isDryRun -NonInteractive $isNonInteractive -AlreadyCheckedAdmin $false
            } catch {
                $worker = $null
                Invoke-AiqsSetupWorker -State $state -ApiKey $apiKey -TsAuthKey $effectiveTsAuthKey -DryRun $isDryRun -NonInteractive $isNonInteractive -AlreadyCheckedAdmin $false -JoinMode $joinMode -Secrets $allSecrets -Strings $script:aiqsUiStrings
            }

            $printSecrets = @()
            if (-not $isDryRun) {
                $printSecrets = $allSecrets
            }
            $finalSnapshot = Invoke-AiqsNonInteractiveSetup -State $state -Worker $worker -Secrets $printSecrets

            if ($isDryRun) {
                Write-Host (Get-AiqsText 'top.dryrun_complete')
                $exitCode = 0
            } else {
                $requiredOk = $true
                for ($index = 0; $index -lt 5; $index++) {
                    if ($finalSnapshot.steps[$index].state -notin @('done', 'skipped')) {
                        $requiredOk = $false
                    }
                }
                if ([bool]$finalSnapshot.success -and $requiredOk) {
                    Write-Host (Get-AiqsText 'top.setup_succeeded')
                    $exitCode = 0
                } else {
                    Write-Host (Get-AiqsText 'top.setup_failed')
                    $exitCode = 1
                }
            }
        } else {
            try {
                $worker = Start-AiqsSetupWorker -State $state -ApiKey $apiKey -TsAuthKey $effectiveTsAuthKey -JoinMode $joinMode -Secrets $allSecrets -Strings $script:aiqsUiStrings -DryRun $false -NonInteractive $false -AlreadyCheckedAdmin $true
            } catch {
                $worker = $null
                Write-Host (Get-AiqsText 'top.runspace_fallback')
                Invoke-AiqsSetupWorker -State $state -ApiKey $apiKey -TsAuthKey $effectiveTsAuthKey -DryRun $false -NonInteractive $false -AlreadyCheckedAdmin $true -JoinMode $joinMode -Secrets $allSecrets -Strings $script:aiqsUiStrings
            }

            try {
                [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            } catch {
            }

            $context = New-AiqsChatContext -State $state -Worker $worker -ApiKey $apiKey -TsAuthKey $effectiveTsAuthKey -Secrets $allSecrets
            if (Test-AiqsCanUseSplit) {
                $convertToLinear = Invoke-AiqsSplitChat -Context $context
                if ($convertToLinear -and -not [bool]$context['ExitRequested']) {
                    Invoke-AiqsLinearChat -Context $context
                }
            } else {
                Invoke-AiqsLinearChat -Context $context
            }
            $exitCode = 0
        }
    }
} catch {
    $safeError = Get-AiqsRedactedText -Text $_.Exception.Message -Secrets $allSecrets
    Write-Host ((Get-AiqsText 'top.fatal') -f $safeError)
    $exitCode = 1
} finally {
    Stop-AiqsWorker -Worker $worker -Secrets $allSecrets
    Scrub-AiqsHistoryFile -Secrets $allSecrets
    Remove-AiqsEnvSecrets
    if ($null -ne $context) {
        try {
            $context['ApiKey'] = $null
            $context['TsAuthKey'] = $null
            $context['Secrets'] = @()
            $context['History'].Clear()
            $context['Display'].Clear()
            $context['InputBuffer'].Length = 0
        } catch {
        }
    }
    $apiKey = $null
    $tsAuthKeyLegacy = $null
    $tsAuthKeyLong = $null
    $tsAuthKeyTemp = $null
    $effectiveTsAuthKey = $null
    $allSecrets = $null
    $context = $null
    $innerScript = $null
    $innerLines = $null
    $encodedCommand = $null
    $launchArguments = $null
    $escapedApiKey = $null
    $escapedTsAuthKeyLegacy = $null
    $escapedTsAuthKeyLong = $null
    $escapedTsAuthKeyTemp = $null
    $escapedJoinMode = $null
    $escapedHostnameSuffix = $null
    $worker = $null
}

if ($isDryRun) {
    $exitCode = 0
}

if ($scriptFileMode -and ($isDryRun -or $isNonInteractive)) {
    $global:LASTEXITCODE = $exitCode
    exit $exitCode
}

$global:LASTEXITCODE = $exitCode
return
