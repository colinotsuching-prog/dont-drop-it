-- Native rooms for servers without session mesh content. CollisionData remains
-- the single source of truth for every wall, stair, seat and vault route.
local Art=require(script.Parent.ArcadeArt)
local Collisions=require(game.ReplicatedStorage.DontDrop.CollisionData)
local V,CF,spin=Vector3.new,CFrame.new,CFrame.Angles
local ball,tube=Enum.PartType.Ball,Enum.PartType.Cylinder
local accents={"red","blue","yellow","green","violet"}
local signs={-1,1}
local floors={Classroom="carpet",LivingRoom="oak",Gym="maple",Supermarket="floorstone"}

local function chairFeet(draw,cf,size,token)
    local h=cf.Y-size.Y/2
    for _,i in ipairs(signs) do for _,j in ipairs(signs) do
        draw("Chair foot",V(.18,h,.18),cf*CF(i*size.X*.36,-(size.Y+h)/2,j*size.Z*.36),token)
    end end
end

local function furnish(draw,key,item,index)
    local n,s=item.name,V(table.unpack(item.s))
    local cf=CF(V(table.unpack(item.p)))*(item.rotation and spin(table.unpack(item.rotation)) or spin(0,item.yaw or 0,0))
    local color="ink"
    local function add(label,size,x,y,z,token,shape)
        return draw(label,size,cf*CF(x,y,z),token,shape)
    end
    if n=="Floor" then color=floors[key]
    elseif n=="Ceiling" then color="ceiling"
    elseif n=="Right glazed wall" or n:find("window boundary") then
        color="glass"
        for j=-1,1 do
            local side=s.X<s.Z
            add("Window mullion",V(side and .45 or .4,s.Y,side and .4 or .45),side and 0 or j*s.X*.33,0,side and j*s.Z*.33 or 0,"white")
        end
        add("Transom",V(s.X+.1,.45,s.Z+.1),0,s.Y*.23,0,"white")
    elseif n:find("wall") and n~="Fixed wall storage" then
        color=key=="Gym" and "wallwhite" or "plaster"
        if s.Y>10 then
            local height=key=="Gym" and 8 or key=="Supermarket" and 8.5 or 3.9
            local side=s.X<s.Z
            local width,depth=s.X+(side and .26 or 0),s.Z+(side and 0 or .26)
            if key~="Supermarket" then
                add("Paneling",V(width,height,depth),0,(height-s.Y)/2,0,key=="Gym" and "padblue" or key=="LivingRoom" and "trim" or "WD_Sage")
            else
                add("Store stripe",V(width,1.25,depth),0,height-s.Y/2,0,"rack")
            end
            add("Rail",V(width+.08,.26,depth+.08),0,height-s.Y/2,0,"white")
        end
    elseif n=="Molded chair seat" or n=="Chair back" or n:find("Dining ") and n~="Dining tabletop" and n~="Dining leg" then
        color=key=="Classroom" and "navy" or "linen"
        if n:find("seat") then chairFeet(draw,cf,s,"ink") end
    elseif n:find("desk leg") or n=="Desk leg" or n=="Dining leg" or n=="Bench leg" then color="metal"
    elseif n=="Maple rounded desk" or n=="Teacher desk top" then
        color="oak"
        add("Orange piping",V(s.X,.1,s.Z),0,-.2,0,"oakedge")
        local c=accents[1+index%5]
        add("Binder",V(1.67,.18,1.27),-.69,.29,.16,c)
        add("Pages",V(1.54,.1,1.28),-.69,.29,.18,"paper")
        add("Binder spine",V(.18,.21,1.29),-1.47,.3,.16,c)
        draw("Pencil",V(1.54,.11,.11),cf*CF(1.07,.24,.35)*spin(0,.33,0),"orange",tube)
    elseif n=="Fixed wall storage" or n=="Fixed cubby storage" or n=="Tall classroom bookcase" then
        color="cabinet"
        if n=="Fixed wall storage" then
            add("Cabinet pull",V(.2,.2,1.4),2,1,0,"teal")
            add("Counter",V(4.2,.16,6.9),0,1.78,0,"oak")
        elseif n=="Fixed cubby storage" then
            for row=-1,1 do for col=-1,1 do
                add("Toy bin",V(.22,1.35,2.93),-1.25,1.63*row,col*3.22,accents[1+(index+row+col)%5])
                add("Handle",V(.1,.22,1.12),-1.39,1.63*row+.26,col*3.22,"paper")
            end end
        else
            for row=-1,1 do for col=-4,4 do
                add("Storybook",V(.89,2.15,.32),col*1.11,row*3,1.16,accents[1+(row+col)%5])
            end end
        end
    elseif n:find("Sofa") or n=="Seat cushion" then
        color=cf.Z<0 and "linen" or "fabric"
        if n=="Sofa base" then
            add("Plinth",V(s.X-.5,.8,s.Z-.5),0,-.86,0,"walnut")
        elseif n=="Seat cushion" then color=color.."light"
        elseif n=="Sofa back" then
            for i=-1,1 do
                add(n,V(s.X/3-.07,s.Y,s.Z),i*s.X/3,0,0,color)
            end
            if n=="Sofa back" then
                for _,i in ipairs(signs) do
                    draw("Throw pillow",V(1.85,1.85,.85),cf*CF(i*s.X*.34,0,cf.Z<0 and .87 or -.87)*spin(0,0,.28*i),i==1 and "fabric" or "linenlight")
                end
            end
            return
        end
    elseif n=="Bench seat" then
        color="pink"
        if key=="LivingRoom" then chairFeet(draw,cf,s,"walnut") end
    elseif n=="Island countertop" or n=="Dining tabletop" or n=="Worktop" then color="stone"
    elseif n=="Back cabinet" or n=="Wall cupboard" then
        color="cabinet"
        add("Pull",V(1.34,.15,.13),0,n=="Back cabinet" and 1.45 or -1.8,s.Z/2+.072,"metal")
    elseif n=="Refrigerator" then
        color="steel"
        for _,i in ipairs(signs) do
            add("Fridge door",V(2.93,9.86,.12),i*1.49,0,s.Z/2,"metal")
            add("Pull",V(.16,2.6,.23),i*.44,.48,s.Z/2+.18,"white")
        end
    elseif n=="Gallery bookcase" then
        color="cabinet"
        for j=-1,1 do
            for k=-3,3 do
                add("Book",V(1.07,2.1,.24),1.39*k,j*2.66,s.Z/2,accents[(j+k)%5+1])
            end
        end
    elseif n=="Studio display" then
        color="charcoal"
        add("Screen",V(s.X-.5,s.Y-.5,.11),0,0,s.Z/2,"blackglass")
        add("Stand",V(3,.53,.65),0,-3.32,0,"charcoal")
    elseif n=="Low cabinet" then
        color="cabinet"
        for i=-2,2 do add("Pull",V(1.4,.2,.17),i*4,.72,s.Z/2,"metal") end
    elseif n=="Gallery settee" or n=="Floating shelf" then color="fabric"
    elseif n=="Interior partition" or n=="Return post" or n=="Stair support" then color="plaster"
    elseif n=="Basket support" then color="padblue"
    elseif n:find("Coffee table") or n=="Island body" then color="walnut"
    elseif n:find("Floor stair") then color="oaklight"
    elseif n:find("rail") or n:find("safety") then
        color="glass"
        add("Handrail",V(s.X+.12,.24,s.Z+.12),0,s.Y/2,0,"ink")
    elseif n:find("mezzanine") or n:find("Kitchen") then color="trim"
    elseif n:find("Bleacher") then color=n=="Bleacher bench" and "seatblue" or "aluminium"
    elseif n=="Produce island" then
        local fruit={"yellowfruit","yellowfruit","greenlight","redfruit","orangefruit","greenlight","yellowfruit","redfruit","greenlight"}
        local token=fruit[1+math.floor((cf.Z+22)/24+.5)*3+math.floor((cf.X+25)/25+.5)]
        add("Bin",V(11.86,2.7,7.86),0,-.57,0,"pine_dark")
        for _,side in ipairs(signs) do
            for row=0,2 do add("Crate slat",V(12,.74,.14),0,-1.44+row*.88,side*3.95,"pine") end
            add("Tray edge",V(.18,.4,8),side*5.9,.97,0,"pine_light")
        end
        add("Tray",V(12,.21,8),0,.82,0,"pine_light")
        for x=-3,3 do for z=-2,2 do
            local c=z<0 and token=="orangefruit" and "redfruit" or z>0 and token=="redfruit" and cf.Z>20 and "yellowfruit" or token
            add("Produce",V(1.57,1.15,1.43),x*1.63,1.37,z*1.49,c,ball)
        end end
        return
    elseif n:find("Tall ") then
        color="rack"
        local side=n=="Tall juice shelving"
        for row=-1,1 do
            local y=row*s.Y*.29
            add("Shelf",V(s.X+.43,.16,s.Z+.43),0,y-1,0,"white")
            for i=-3,3 do
                local x=side and -s.X/2 or s.X*i/7
                local z=side and s.Z*i/7 or s.Z/2
                add("Display",V(side and .65 or s.X/8,1.68,side and s.Z/8 or .65),x,y,z,accents[1+(row+index+i)%5])
            end
        end
    elseif n=="Checkout counter" then
        color="rack"
        add("Countertop",V(s.X+.13,.28,s.Z+.12),0,s.Y/2-.14,0,"white")
        for _,k in ipairs(signs) do
            add("Drawer",V(2,.52,2.22),0,1.89,2.9*k,"ink")
            add("Register",V(.44,1.43,2.17),0,2.82,2.9*k,"blackboard")
        end
    end
    draw(n,s,cf,color)
end

local function classroom(draw)
    draw("Board frame",V(40,9.6,.35),CF(0,8.8,-41.45),"frame")
    draw("Chalkboard",V(39.3,8.9,.13),CF(0,8.8,-41.2),"board")
    for _,x in ipairs({-25,25}) do
        draw("Bulletin",V(8.4,9.7,.23),CF(x,9.5,-41.35),"teal")
        for row=-1,1 do for _,i in ipairs(signs) do
            draw("Paper",V(3.2,2.4,.09),CF(x+1.92*i,9.5+row*2.9,-41.17),"white")
            draw("Pin",V(.45,.45,.17),CF(x+1.92*i,10.4+row*2.9,-41),"red",ball)
        end end
    end
    for _,x in ipairs({-24,0,24}) do for _,z in ipairs({-28,-4,20}) do
        draw("Ceiling light",V(8,.18,3.7),CF(x,17.69,z),"lightcool")
    end end
    for i=-4,4 do
        draw("Class art",V(.14,5.4,5.5),CF(-35.43,9,i*7),"paper")
        draw("Class artwork",V(.19,3.4,3.4),CF(-35.28,9,i*7),accents[i%5+1],ball)
    end
end

local function loft(draw)
    draw("Woven rug",V(32,.1,26),CF(0,.06,6.5),"rug")
    for _,i in ipairs(signs) do
        draw("Border",V(32,.03,.27),CF(0,.125,6.5+i*12.87),"fabric")
        draw("Border",V(.27,.03,26),CF(i*15.87,.125,6.5),"fabric")
        draw("Table lamp",V(1.6,2.3,1.6),CF(20+i*8.5,4.65,-18.09),"lightwarm")
    end
    for i=0,13 do
        draw("Loft fascia",V(3.96,1.52,.12),CF(-19.8+4*i,15.3,-15.95),i%2==0 and "red" or "white")
    end
    for _,x in ipairs({-11,-1}) do
        draw("Picture frame",V(8,5.65,.26),CF(x,24.1,-33.85),"trim")
        draw("Sky print",V(7.45,5.1,.15),CF(x,24.1,-33.67),"oakpale")
    end
    for _,x in ipairs({-25,-8,9,26}) do
        for _,z in ipairs({-22,5,26}) do
            draw("Drop",V(.25,2,.25),CF(x,31,z),"charcoal")
            draw("Pendant",V(4,.8,3.6),CF(x,29.7,z),"charcoal")
            draw("Lamp",V(3.8,.27,3.4),CF(x,29.18,z),"lightwarm")
        end
    end
end

local function market(draw)
    for x=-40,40,4 do draw("Tile",V(.045,.024,83),CF(x,.01,0),"floorline") end
    for z=-38,38,4 do draw("Tile",V(87,.024,.045),CF(0,.01,z),"floorline") end
    for i=-12,12 do
        local c=i%2==0 and "redfruit" or "white"
        draw("Awning",V(2.124,.23,6.52),CF(3+i*2.124,9.68,-37.85)*spin(.335,0,0),c)
        draw("Valance",V(2.124,1.03,.39),CF(3+i*2.124,8.19,-34.815),c)
    end
    for _,x in ipairs({-40,-20,0,20,40}) do
        draw("Ceiling girder",V(1.1,1.34,83.5),CF(x,21.22,0),"rack")
        for _,k in ipairs(signs) do draw("Pier",V(1.09,22,.96),CF(x,11,k*41.37),"rack") end
    end
    for z=-22,38,20 do
        draw("Crossbeam",V(87.5,1.35,1.2),CF(0,21.22,z),"rack")
    end
    for z=-35,35,7 do draw("Clerestory",V(.16,5.4,6.73),CF(-43.6,14.7,z),"blue") end
    for _,x in ipairs({-29,-10,10,29}) do
        for _,z in ipairs({-32,-12,8,28}) do
            draw("Stem",V(.17,3,.17),CF(x,20.4,z),"rack")
            draw("Pendant",V(3.54,.6,3.45),CF(x,18.88,z),"rack")
            draw("Lamp",V(3.37,.16,3.3),CF(x,18.54,z),"lightwarm")
        end
    end
end

local function gym(draw)
    local function circle(x,y,r,width,token)
        for i=1,24 do
            local a=i*math.pi/12
            draw("Court ring",V(width,width,r*.266),CF(x+math.cos(a)*r,y,-math.sin(a)*r)*spin(0,a,0),token)
        end
    end
    draw("Center line",V(.16,.03,56),CF(0,.02,0),"courtwhite")
    circle(0,.02,6,.13,"courtwhite")
    for _,i in ipairs(signs) do
        draw("Sideline",V(103,.04,2.8),CF(0,.02,i*29.7),"navycourt")
        draw("Baseline",V(2.8,.04,62),CF(i*50.2,.02,0),"navycourt")
        draw("Key",V(16.6,.03,14),CF(i*40.2,.02,0),"navycourt")
        circle(i*31.9,.061,7,.13,"courtwhite")
        draw("Upright",V(1.62,3.42,1.3),CF(i*51.4,7.39,0),"ink")
        draw("Boom",V(5.73,.85,.85),CF(i*49.2,10.13,0)*spin(0,0,-.416*i),"ink")
        draw("Backboard",V(.25,6.44,9.67),CF(i*46.6,13.37,0),"glass")
        for _,j in ipairs(signs) do
            draw("Side",V(.35,6.8,.36),CF(i*46.6,13.26,4.97*j),"white")
            draw("Guard",V(.43,.38,10.24),CF(i*46.6,13.26+3.42*j,0),"padblue")
        end
        draw("Bracket",V(.78,.25,.86),CF(i*46.2,10.57,0),"rimorange")
        circle(i*44.55,10.58,1.45,.17,"rimorange")
        for j=0,9 do
            local a=j*math.pi/5
            draw("Net",V(.074,2.5,.074),CF(i*44.55,9.42,0)*spin(0,a,0)*CF(1.08,0,0)*spin(0,0,-.31),"netwhite")
        end
        for j=-3,3 do draw("High window",V(.18,5,11),CF(i*55.45,26,j*13),"blue") end
    end
    draw("Scoreboard frame",V(25.3,8.52,1.11),CF(0,16.3,-49.11),"white")
    local face=draw("Scoreboard",V(24.82,8.04,.2),CF(0,16.3,-48.48),"scoreblack")
    local gui=Instance.new("SurfaceGui")
    gui.Face=Enum.NormalId.Back
    gui.CanvasSize=Vector2.new(1241,402)
    gui.Parent=face
    local text=Instance.new("TextLabel")
    text.Size=UDim2.fromScale(1,1)
    text.BackgroundTransparency=1
    text.Font=Enum.Font.FredokaOne
    text.TextColor3=Color3.new(1,1,1)
    text.TextSize=108
    text.Text="HOME     10:00     AWAY\n0                         0"
    text.Parent=gui
    for _,z in ipairs({-25,0,25}) do
        draw("Truss",V(111,1.1,.65),CF(0,30,z),"roofdark")
        for _,x in ipairs({-36,-12,12,36}) do
            draw("Hanger",V(.4,5.9,.4),CF(x,32,z),"roofdark")
            draw("High bay",V(5,.3,2.3),CF(x,29,z),"lightcool")
        end
    end
end

-- Keep the revised palette local so changing these rooms leaves other playsets alone.
local palette={
    Gym={roofdark="212E51",seatblue="24458C",navycourt="203977",padblue="284986",wallwhite="D4D3DF",maple="EAB17D",ceiling="263352"},
    LivingRoom={fabric="293556",fabriclight="384465",linen="E9D4BD",linenlight="F9EADB",walnut="895836",cabinet="313B56",rug="E6D6C7",oak="DAA573",oaklight="E6AF70",plaster="DCC7BB",blackglass="17192A"},
    Supermarket={floorline="868493",floorstone="BBBAC7",plaster="D5CFC9",rack="293D76",pine="CB8751",pine_dark="363944",pine_light="454753"},
}
for _,room in pairs(palette) do
    for key,value in pairs(room) do room[key]=Color3.fromHex(value) end
end
local layouts={Classroom=classroom,LivingRoom=loft,Supermarket=market,Gym=gym}
return function(name,model)
    local key=name:gsub(" ","")
    if require(script.Parent.PortableRooms)(key,model) then return end
    local brush=Art.brush(model,key)
    local colors=palette[key]
    local function draw(label,size,pose,token,shape)
        local part=brush(label,size,pose,token,shape)
        if colors and colors[token] then part.Color=colors[token] end
        return part
    end
    for index,item in ipairs(Collisions[name]) do
        furnish(draw,key,item,index)
        if index%48==0 then task.wait() end
    end
    layouts[key](draw)
    model:SetAttribute("NativeRoom",true)
end
