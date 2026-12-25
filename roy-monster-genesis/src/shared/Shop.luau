--!nonstrict
-- Nur Farben, keine Verbindung zu Kampf, Ökonomie oder Freischaltungen.
local Shop={}
-- ID 0 = Vorschau. Ausschließlich Pässe dieses Erlebnisses eintragen.
Shop.order={"original","fern","ice","sun","jade","royal","nova"}
Shop.items={
 original={name="Original",need=0},
 fern={name="Waldlicht",need=0,base="287359",trim="A7FFD3",gem="FFE4A1"},
 ice={name="Gletscher",need=5,base="3973C1",trim="C6FAFF",gem="6599F9"},
 sun={name="Abendrot",need=20,base="A14746",trim="FFB066",gem="FFF1AE"},
 jade={name="Jadegold",passId=0,base="136063",trim="FFD371",gem="5FF6BF"},
 royal={name="Königsblau",passId=0,base="353488",trim="F6C560",gem="AADFFF"},
 nova={name="Supernova",passId=0,base="71277A",trim="FF90BF",gem="83FAFF"},
}
function Shop.allowed(profile,key,verified)
 if type(key)~="string" then return false end
 local item=Shop.items[key]
 if item==nil then return false end
 if item.passId~=nil then
  return item.passId>0 and verified~=nil and verified[key]==true
 end
 local count=0
 for _ in pairs(profile.forms) do count+=1 end
 return count>=item.need
end
function Shop.active(profile,verified)
 if Shop.allowed(profile,profile.paint,verified) then return profile.paint end
 return "original"
end
return Shop
