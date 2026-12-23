-- The same toy-box palette is used on the Blender batches, the lightweight
-- rooms, and the 3D scenes cloned for voting. All geometry here is decorative.
local Art = {}
local V, CF = Vector3.new, CFrame.new
local colors = {
    common = {
        ceiling="FFFBF0", plaster="FFEBD0", paper="FFFCED", glass="90E8FF",
        lightwarm="FFF1C0",lightcool="ECFFFF",metal="5873A3",steel="7698C6",
        red="FF4266",blue="238BF5",yellow="FFD238",green="50D58A",orange="FF8A32",
        teal="12B9B0",ink="253563",white="FFFEF6",violet="8961EF",pink="FF79B3",
        WD_Oak="FFAE57",WD_Walnut="915480",WD_Trim="FFFEED",WD_Sage="44CFBE",
        WD_Cork="FFB05A",WD_Paper="FFFAE3",WD_Ink="384474",WD_Teal="11B6B4",
        WD_Coral="FF616E",WD_Gold="FFCB31",WD_Blue="399CFF",WD_Leaf="5BD65D",
        WD_Linen="FFB588",WD_Navy="4557CA",WD_Metal="5C75B5",
        WD_BrickA="A3E2FF",WD_BrickB="B4E6FF",WD_BrickC="A1D6FF",WD_Mortar="7DC7EB",
        WD_TileA="9BF1D9",WD_TileB="B8F8DC",WD_TileC="88EACE",WD_Orange="FF902A",WD_Red="FF4459",
    },
    Classroom = {
        -- "carpet" is the material identifier baked into the existing floor.
        carpet="D9D6CE",plaster="F1EBDD",sage="AFBFAB",ceiling="EAE9E2",
        board="46695F",cabinet="D2BF9E",frame="898E89",glass="CFDFE3",
        navy="465F7D",oak="DDB989",oakedge="B38C60",metal="51585D",steel="798183",
        paper="F3F0E6",white="F7F5EF",lightcool="FFFDF6",lightwarm="FFF2D7",
        ink="3E4850",rubber="383F40",binder_lining="4E555E",pencil_wood="E2BF91",
        pencil_graphite="474644",pencil_eraser="CC8883",
        red="B95F4F",blue="5D829F",yellow="DBB258",green="75936B",orange="C98649",
        teal="62897E",violet="897691",pink="D88D87",
        WD_Oak="C6A67A",WD_Trim="F2EEE1",WD_Sage="91A990",WD_Cork="B99166",
        WD_Paper="F2EEDF",WD_Ink="4E575A",WD_Teal="62877B",WD_Coral="BC7363",
        WD_Gold="D7AD61",WD_Blue="6486A1",WD_Leaf="769467",
    },
    LivingRoom = {
        blackglass="31385F",brass="FFB62B",cabinet="63DDCC",charcoal="453A78",
        fabric="8364EE",fabricdark="5645AF",fabriclight="B49BFF",leaf="1CB48A",leaflight="8DE45E",
        leather="FF6376",leatherdark="CF4570",leatherlight="FF9C7B",linen="FFE493",linenlight="FFF6C2",
        oak="FFC488",oaklight="FFCE91",oakpale="FFD797",oakmid="FFC682",oakdark="F7B371",
        plaster="FFE0C8",rug="55D8E3",rugline="EBFFFF",stone="FCF6ED",trim="FFF6D9",walnut="734782",
    },
    Supermarket = {
        blackboard="334481",floorline="9ACADD",floorstone="C2F1E7",greenfruit="6DCE37",
        greenlight="ABED46",leaf="0BA971",leaflight="4CE880",orangefruit="FF861D",
        pine="FFB534",pine_dark="D96230",pine_light="FFDA69",plaster="FFE8A8",
        price="FFE135",rack="35518A",redfruit="FB3451",redlight="FF7961",stem="449838",yellowfruit="FFE439",
    },
    Gym = {
        aluminium="81B4EC",courtwhite="FFFEF0",doorwood="FFAE2C",maple="FFCA6D",
        mapledark="FFB24D",maplelight="FFD687",navycourt="304AC7",netblack="495895",
        netwhite="F9FEFF",padblue="278CF9",railmetal="475BA2",rimorange="FF592B",roofdark="639BD4",
        roofwhite="E1FCFF",scoreblack="253472",scoregold="FFE737",seatblue="5364E9",wallwhite="A4DBFA",
    },
}
for _,set in pairs(colors) do
    for name,hex in pairs(set) do set[name]=Color3.fromHex(hex) end
end

-- Relief mesh batches store the original swatch in their color field.
-- Respect the same per-room overrides as the named materials and native rooms.
function Art.paintClassroomTrim(model)
    local swatches={}
    for token,color in pairs(colors.common) do
        if colors.Classroom[token] then swatches[color:ToHex()]=colors.Classroom[token] end
    end
    for _,part in ipairs(model:GetChildren()) do
        if part:IsA("MeshPart") then part.Color=swatches[part.Color:ToHex()] or part.Color end
    end
end

function Art.paint(part,key,material)
    local token = material:gsub("%.%d+$","")
    if key=="Classroom" and token=="plaster" and
        (part.Name=="Classroom_plaster_001" or part.Name=="Front teaching wall") then
        token="sage"
    end
    local palette = colors[key]
    part.Color = (palette and palette[token]) or colors.common[token] or part.Color
    part.Material = Enum.Material.SmoothPlastic
    part.Reflectance = 0
    part.CastShadow = true
    if token:match("^WD_") then part:SetAttribute("WallDetail",true) end
    if key=="Classroom" and token=="carpet" then
        part.Material=Enum.Material.CeramicTiles
    elseif token=="glass" then
        part.Transparency=.52
        part.CastShadow=false
    elseif token=="lightcool" or token=="lightwarm" then
        part.Material=Enum.Material.Neon
        part.CastShadow=false
    end
end

function Art.brush(model,key)
    return function(label,size,pose,token,shape)
        local part=Instance.new("Part")
        part.Name=label
        part.Anchored=true
        part.CanCollide=false
        part.CanTouch=false
        part.CanQuery=false
        part.TopSurface=Enum.SurfaceType.Smooth
        part.BottomSurface=Enum.SurfaceType.Smooth
        part.Size=size
        part.CFrame=pose
        if shape==Enum.PartType.Ball then
            local mesh=Instance.new("SpecialMesh")
            mesh.MeshType=Enum.MeshType.Sphere
            mesh.Parent=part
        elseif shape then part.Shape=shape end
        Art.paint(part,key,token)
        part.Parent=model
        return part
    end
end

local ball=Enum.PartType.Ball
local function cloud(draw,x,y,z,s)
    for _,p in ipairs({{-1,0,1.5},{.02,.36,2.1},{1.2,.05,1.4}}) do
        draw("Cloud puff",V(p[3],p[3]*.85,.24)*s,CF(x+p[1]*s,y+p[2]*s,z),"white",ball).CastShadow=false
    end
end

-- Flat relief illustrations stay clear of the play space. No text in class.
local function balloon(draw,cf,s,c)
    local function oval(name,x,y,z,w,h,d,token)
        draw(name,V(w,h,d)*s,cf*CF(x*s,y*s,z*s),token,ball).CastShadow=false
    end
    oval("Sticker edge",0,0,0,2.2,2.64,.105,"white")
    oval("Balloon sticker",0,0,.064,2,2.42,.1,c)
    oval("Printed glint",-.43,.6,.12,.34,.46,.055,"white")
    oval("Knot",0,-1.26,.08,.36,.36,.09,c)
    for _,x in ipairs({-.36,.36}) do oval("Dot eyes",x,-.12,.14,.14,.26,.055,"ink") end
    for i=0,6 do
        local a=math.pi*i/6
        oval("Smile",.23*math.cos(a),-.36-.15*math.sin(a),.14,.14,.105,.04,"ink")
    end
end

local function pennants(draw,z,width,height,n)
    local palette={"red","yellow","teal","violet","orange"}
    local function pos(i) return V(width*(i/n-.5),height-1.65*math.sin(i*math.pi/n),z) end
    for i=1,n do
        local a,b=pos(i-1),pos(i)
        local center=(a+b)/2
        local cf=CF(center)*CFrame.Angles(0,0,math.atan2(b.Y-a.Y,b.X-a.X))
        draw("Bunting cord",V((b-a).Magnitude+.04,.075,.075),cf,"ink").CastShadow=false
        local edge=math.min(1.1,width/n*.46)
        draw("Diamond bunting",V(edge,edge,.09),cf*CF(0,-edge*.68,0)*CFrame.Angles(0,0,math.pi/4),palette[1+(i-1)%5]).CastShadow=false
    end
end
function Art.decorate(model,key)
    local draw=Art.brush(model,key)
    if key=="Classroom" then
        pennants(draw,-40.1,59,17.32,22)
        cloud(draw,-12,9.9,-40.84,1.65)
        cloud(draw,12,7.9,-40.84,1.3)
        balloon(draw,CF(0,9,-40.58)*CFrame.Angles(0,0,-.14),2.3,"red")
        for _,side in ipairs({-1,1}) do
            for i=1,3 do
                draw("Chalk rays",V(1.4,.2,.075),CF(side*4.2,9+(i-2)*1.55,-40.56)*CFrame.Angles(0,0,side*(i-2)*.45),"blue").CastShadow=false
            end
        end
    elseif key=="LivingRoom" then
        -- A candy-striped valance and an oversized sky mural above the loft.
        for i=0,24 do
            draw("Scalloped awning",V(2.1,1.1,.36),CF(-12.7+i*2.08,14.52,-19.76),i%2==0 and "leather" or "white",ball)
        end
        cloud(draw,-32,26.9,-39,1.55)
        for _,x in ipairs({-8,12,32}) do
            local lamp=CF(x,24.15,6)
            draw("Pendant wire",V(.1,5.6,.1),lamp*CF(0,3,0),"charcoal")
            draw("Pendant dome",V(3.8,2.9,3.8),lamp,x==12 and "teal" or "yellow",ball)
            draw("Frosted diffuser",V(3.4,1.1,3.4),lamp*CF(0,-.83,0),"lightwarm",ball)
        end
    elseif key=="Supermarket" then
        for i=-12,12 do
            local c=i%2==0 and "redfruit" or "white"
            draw("Fruit stand canopy",V(3.27,1.6,2.75),CF(3.1+i*3.24,9.68,-35.35),c,ball)
            draw("Canvas stripe",V(3.24,.23,3.6),CF(3.1+i*3.24,10.6,-36.88)*CFrame.Angles(.40,0,0),c)
        end
    elseif key=="Gym" then
        for _,side in ipairs({-1,1}) do
            draw("Varsity stripe",V(110,.9,.13),CF(0,12.2,side*49.08),"rimorange")
            draw("Varsity trim",V(110,.3,.13),CF(0,11.45,side*49.08),"courtwhite")
        end
        balloon(draw,CF(0,20.5,-49.03),3.65,"doorwood")
    end
    model:SetAttribute("ArcadeArt",true)
end
return Art
