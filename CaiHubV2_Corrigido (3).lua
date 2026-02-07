local Library = loadstring(game:HttpGet("https://pastefy.app/9iwJYawM/raw"))()
local Janela = Library:CreateWindow("Cai Hub V2")

-- --- SERVIÇOS DO ROBLOX ---
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

-- --- VARIÁVEIS DE ESTADO ---
local velocidadeAtivo, puloInfinitoAtivo, noclipAtivo = false, false, false
local flyState, espAtivo, espVidaAtivo = false, false, false
local flingAtivo, antiFlingAtivo = false, false
local xrayAtivo = false
local velocidadeGlobal = 16
local flyCarAtivo = false
local invisivelAtivo = false
local autoInteragirAtivo = false

-- Tabelas de Suporte
local originalTransparencies = {}
local conexaoXrayDescendant
local FlyTrack, FlyLV, FlyAV, FlyAtt
local conexaoFling, conexaoAntiFling
local conexaoAutoInteragir

-- NOVO: Variáveis de controle do Auto Interagir
local promptsInteragidos = {} -- Tabela para rastrear prompts já interagidos
local COOLDOWN_INTERACAO = 0.3 -- 0.3 segundos entre interações (mais rápido)
local DISTANCIA_MAXIMA = 100 -- Distância máxima para interagir (MUITO MAIOR - 100 studs)
local FORCAR_DISTANCIA = true -- Força interação mesmo além da distância original do prompt

-- --- VARIÁVEIS INVISIBILIDADE ---
local currentSeat = nil
local invis_transparency = 0.75
local voidLevelYThreshold = -50
local charAddedConnection

-- --- FUNÇÕES AUXILIARES ---
local function LimparTudo()
    for _, p in pairs(Players:GetPlayers()) do
        if p.Character then
            local h = p.Character:FindFirstChild("ESPHighlight")
            if h then h:Destroy() end
            local nameTag = p.Character:FindFirstChild("ESPNameTag")
            if nameTag then nameTag:Destroy() end
            if p.Character:FindFirstChild("Head") and p.Character.Head:FindFirstChild("VidaBBG") then
                p.Character.Head.VidaBBG:Destroy()
            end
        end
    end
end

local function applyXRay(part)
    if not part:IsA("BasePart") or part:IsA("Terrain") then return end
    if part.Name == "Baseplate" or part.Name == "Base" then return end
    
    for _, player in pairs(Players:GetPlayers()) do
        if player.Character and part:IsDescendantOf(player.Character) then return end
    end

    if not originalTransparencies[part] then
        originalTransparencies[part] = part.Transparency
    end
    part.Transparency = 0.7
end

-- --- FUNÇÕES FLY CAR ---
local function GetVehicle()
    local char = LocalPlayer.Character
    if not char then return nil end
    
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return nil end
    
    local seat = hum.SeatPart
    if seat and seat:IsA("VehicleSeat") then
        return seat.Parent
    end
    
    return nil
end

-- --- FUNÇÕES INVISIBILIDADE ---
local function setCharacterTransparency(transparency)
    pcall(function()
        local character = LocalPlayer.Character
        if character then
            for _, part in pairs(character:GetDescendants()) do
                if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
                    part.Transparency = transparency
                end
            end
        end
    end)
end

local function ForceCleanupInvis()
    pcall(function()
        if currentSeat and currentSeat.Parent then
            currentSeat:Destroy()
        end
        currentSeat = nil
        
        for _, obj in pairs(Workspace:GetChildren()) do
            if obj.Name == "CAI_InvisChair" then
                obj:Destroy()
            end
        end
        
        setCharacterTransparency(0)
        
        local character = LocalPlayer.Character
        if character then
            local humanoid = character:FindFirstChildOfClass("Humanoid")
            if humanoid then
                humanoid.Sit = false
                humanoid:ChangeState(Enum.HumanoidStateType.Running)
            end
        end
    end)
end

local function EnableInvis()
    if invisivelAtivo then return end
    invisivelAtivo = true
    
    ForceCleanupInvis()
    
    local character = LocalPlayer.Character
    if not character then return end
    
    local hrp = character:FindFirstChild("HumanoidRootPart")
    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not hrp or not humanoid then return end
    
    local savedPos = hrp.CFrame
    setCharacterTransparency(invis_transparency)
    task.wait(0.05)
    
    local camera = workspace.CurrentCamera
    local oldCameraType = camera.CameraType
    local oldCameraCFrame = camera.CFrame
    
    camera.CameraType = Enum.CameraType.Scriptable
    camera.CFrame = oldCameraCFrame
    
    local underMapPos = Vector3.new(hrp.Position.X, -30, hrp.Position.Z)
    character:MoveTo(underMapPos)
    task.wait(0.12)
    
    if hrp.Position.Y < voidLevelYThreshold then
        hrp.CFrame = savedPos
        invisivelAtivo = false
        setCharacterTransparency(0)
        camera.CameraType = oldCameraType
        return
    end
    
    local Seat = Instance.new("Seat")
    Seat.Name = "CAI_InvisChair"
    Seat.Size = Vector3.new(2, 0.2, 2)
    Seat.Transparency = 1
    Seat.CanCollide = false
    Seat.Anchored = false
    Seat.Parent = Workspace
    Seat.CFrame = hrp.CFrame
    currentSeat = Seat
    
    local torso = character:FindFirstChild("Torso") or character:FindFirstChild("UpperTorso")
    if not torso then
        ForceCleanupInvis()
        invisivelAtivo = false
        camera.CameraType = oldCameraType
        return
    end
    
    local Weld = Instance.new("Weld")
    Weld.Part0 = Seat
    Weld.Part1 = torso
    Weld.Parent = Seat
    
    task.wait(0.05)
    Seat.CFrame = savedPos
    task.wait(0.03)
    
    humanoid:ChangeState(Enum.HumanoidStateType.Seated)
    camera.CameraType = oldCameraType
    
    print("[CAI INVIS] ✓ Invisibilidade ATIVA")
end

local function DisableInvis()
    if not invisivelAtivo then return end
    invisivelAtivo = false
    ForceCleanupInvis()
    print("[CAI INVIS] ✓ Invisibilidade DESATIVADA")
end

-- --- CATEGORIA: MOVIMENTAÇÃO ---
Janela:CreateLabel("--- MOVIMENTAÇÃO ---")

Janela:CreateSlider("Velocidade / Força Geral", 16, 500, 16, function(v)
    velocidadeGlobal = v
end)

Janela:CreateToggle("Ativar Velocidade", false, function(state)
    velocidadeAtivo = state
    if LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
        LocalPlayer.Character.Humanoid.WalkSpeed = state and velocidadeGlobal or 16
    end
end)

Janela:CreateToggle("Pulo Infinito (No Ar)", false, function(state)
    puloInfinitoAtivo = state
end)

Janela:CreateToggle("Voar (Fly)", false, function(state)
    flyState = state
    local char = LocalPlayer.Character
    if char and char:FindFirstChild("Humanoid") then
        local hum = char.Humanoid
        if state then
            if FlyTrack then FlyTrack:Stop() end
            local anim = Instance.new("Animation")
            anim.AnimationId = "rbxassetid://15787821495"
            FlyTrack = hum:LoadAnimation(anim)
            FlyTrack:Play()
        else
            if FlyTrack then FlyTrack:Stop(); FlyTrack = nil end
            hum.PlatformStand = false
        end
    end
end)

Janela:CreateToggle("Noclip (Atravessar)", false, function(state)
    noclipAtivo = state
end)

Janela:CreateToggle("Voar com Carro (Fly Car)", false, function(state)
    flyCarAtivo = state
    if not state then
        local char = LocalPlayer.Character
        if char then
            local root = char:FindFirstChild("HumanoidRootPart")
            if root then
                if root:FindFirstChild("StableBV") then root.StableBV:Destroy() end
                if root:FindFirstChild("StableBG") then root.StableBG:Destroy() end
            end
            
            local vehicle = GetVehicle()
            if vehicle then
                for _, part in pairs(vehicle:GetDescendants()) do
                    if part:IsA("BasePart") then
                        if part:FindFirstChild("StableBV") then part.StableBV:Destroy() end
                        if part:FindFirstChild("StableBG") then part.StableBG:Destroy() end
                    end
                end
            end
        end
    end
end)

Janela:CreateToggle("Invisibilidade", false, function(state)
    if state then
        EnableInvis()
    else
        DisableInvis()
    end
end)

-- --- CATEGORIA: VISUAIS ---
Janela:CreateLabel("--- VISUAIS ---")

Janela:CreateToggle("ESP Players (Destaque)", false, function(state)
    espAtivo = state
    if not state then LimparTudo() end
end)

Janela:CreateToggle("ESP Vida (HP %)", false, function(state)
    espVidaAtivo = state
    if not state then LimparTudo() end
end)

Janela:CreateToggle("X-Ray (Ver Através)", false, function(state)
    xrayAtivo = state
    if state then
        for _, part in pairs(Workspace:GetDescendants()) do applyXRay(part) end
        conexaoXrayDescendant = Workspace.DescendantAdded:Connect(function(desc)
            if xrayAtivo then applyXRay(desc) end
        end)
    else
        if conexaoXrayDescendant then conexaoXrayDescendant:Disconnect() end
        for part, original in pairs(originalTransparencies) do
            pcall(function() part.Transparency = original end)
        end
        originalTransparencies = {}
    end
end)

-- --- CATEGORIA: FÍSICA ---
Janela:CreateLabel("--- FÍSICA ---")

Janela:CreateToggle("Fling (Girar e Arremessar)", false, function(state)
    flingAtivo = state
    local char = LocalPlayer.Character
    if char and char:FindFirstChild("HumanoidRootPart") then
        local hrp = char.HumanoidRootPart
        if state then
            if conexaoFling then conexaoFling:Disconnect() end
            conexaoFling = RunService.Heartbeat:Connect(function()
                if flingAtivo then
                    hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(velocidadeGlobal), 0)
                end
            end)
        else
            if conexaoFling then conexaoFling:Disconnect(); conexaoFling = nil end
        end
    end
end)

Janela:CreateToggle("Anti-Fling (Proteção)", false, function(state)
    antiFlingAtivo = state
    local char = LocalPlayer.Character
    if char and char:FindFirstChild("HumanoidRootPart") then
        local hrp = char.HumanoidRootPart
        if state then
            if conexaoAntiFling then conexaoAntiFling:Disconnect() end
            conexaoAntiFling = RunService.Heartbeat:Connect(function()
                if antiFlingAtivo then
                    hrp.AssemblyAngularVelocity = Vector3.zero
                    hrp.AssemblyLinearVelocity = Vector3.zero
                end
            end)
        else
            if conexaoAntiFling then conexaoAntiFling:Disconnect(); conexaoAntiFling = nil end
        end
    end
end)

-- --- CATEGORIA: AUTOMAÇÃO ---
Janela:CreateLabel("--- AUTOMAÇÃO ---")

-- FUNÇÃO AUTO INTERAGIR OTIMIZADA
Janela:CreateToggle("Auto Interagir (Longa Distância)", false, function(state)
    autoInteragirAtivo = state
    
    if state then
        if conexaoAutoInteragir then conexaoAutoInteragir:Disconnect() end
        promptsInteragidos = {} -- Limpa histórico ao ativar
        
        -- Função para encontrar TODOS os ProximityPrompts próximos
        local function encontrarProximityPrompts()
            local char = LocalPlayer.Character
            if not char then return {} end
            
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if not hrp then return {} end
            
            local promptsProximos = {}
            
            -- Busca por ProximityPrompts no Workspace
            for _, obj in pairs(Workspace:GetDescendants()) do
                if obj:IsA("ProximityPrompt") and obj.Enabled then
                    local parent = obj.Parent
                    if parent and parent:IsA("BasePart") then
                        local distancia = (hrp.Position - parent.Position).Magnitude
                        
                        -- FORÇAR interação mesmo de longe (ignora MaxActivationDistance original)
                        if distancia <= DISTANCIA_MAXIMA then
                            -- TRUQUE: Temporariamente aumenta a distância do prompt
                            local distanciaOriginal = obj.MaxActivationDistance
                            
                            table.insert(promptsProximos, {
                                prompt = obj,
                                distancia = distancia,
                                distanciaOriginal = distanciaOriginal
                            })
                        end
                    end
                end
            end
            
            -- Ordena por distância (mais próximo primeiro)
            table.sort(promptsProximos, function(a, b)
                return a.distancia < b.distancia
            end)
            
            return promptsProximos
        end
        
        -- Limpa prompts que não existem mais do histórico
        local function limparHistorico()
            for prompt, _ in pairs(promptsInteragidos) do
                if not prompt or not prompt.Parent then
                    promptsInteragidos[prompt] = nil
                end
            end
        end
        
        -- Loop otimizado que continua funcionando SEMPRE (mesmo parado)
        conexaoAutoInteragir = RunService.Heartbeat:Connect(function()
            if not autoInteragirAtivo then return end
            
            local tempoAtual = tick()
            local promptsProximos = encontrarProximityPrompts()
            
            -- Limpa histórico periodicamente
            if math.random(1, 100) == 1 then
                limparHistorico()
            end
            
            -- Interage com TODOS os prompts próximos continuamente
            for _, info in ipairs(promptsProximos) do
                local prompt = info.prompt
                local ultimaVez = promptsInteragidos[prompt] or 0
                
                -- Só interage se passou o cooldown desde a última interação com ESTE prompt
                if tempoAtual - ultimaVez >= COOLDOWN_INTERACAO then
                    pcall(function()
                        -- FORÇA a distância do prompt temporariamente para permitir interação de longe
                        if FORCAR_DISTANCIA then
                            local distOriginal = prompt.MaxActivationDistance
                            prompt.MaxActivationDistance = DISTANCIA_MAXIMA
                            
                            -- Aguarda um frame para aplicar
                            task.wait(0.01)
                            
                            -- Interage
                            fireproximityprompt(prompt)
                            
                            -- Restaura distância original
                            task.wait(0.01)
                            prompt.MaxActivationDistance = distOriginal
                        else
                            fireproximityprompt(prompt)
                        end
                        
                        promptsInteragidos[prompt] = tempoAtual
                        print("[AUTO INTERAGIR] ✓", prompt.Parent.Name, "| Dist:", math.floor(info.distancia), "studs")
                    end)
                    
                    -- Pequeno delay entre prompts para não sobrecarregar
                    task.wait(0.05)
                end
            end
        end)
        
        print("[AUTO INTERAGIR] ✓ ATIVADO")
        print("→ Alcance:", DISTANCIA_MAXIMA, "studs (LONGA DISTÂNCIA)")
        print("→ Funciona PARADO e EM MOVIMENTO")
        print("→ Cooldown:", COOLDOWN_INTERACAO, "segundos")
    else
        if conexaoAutoInteragir then
            conexaoAutoInteragir:Disconnect()
            conexaoAutoInteragir = nil
        end
        promptsInteragidos = {}
        print("[AUTO INTERAGIR] ✓ DESATIVADO")
    end
end)

-- --- LOOPS TÉCNICOS ---

-- Loop FLY CAR (Separado do Fly normal)
RunService.RenderStepped:Connect(function()
    if flyCarAtivo then
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local vehicle = GetVehicle()

        if vehicle and hum and hum.SeatPart then
            local seat = hum.SeatPart
            local target = vehicle.PrimaryPart or seat
            
            if not target or not target:IsA("BasePart") then
                target = seat
            end
            
            local cam = workspace.CurrentCamera

            local bv = target:FindFirstChild("StableBV") or Instance.new("BodyVelocity")
            if not bv.Parent then
                bv.Name = "StableBV"
                bv.Parent = target
            end
            bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)

            local bg = target:FindFirstChild("StableBG") or Instance.new("BodyGyro")
            if not bg.Parent then
                bg.Name = "StableBG"
                bg.Parent = target
            end
            bg.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
            bg.P = 9e4
            bg.D = 500

            local look = cam.CFrame.LookVector
            bg.CFrame = CFrame.new(target.Position, target.Position + Vector3.new(look.X, 0, look.Z))

            if hum.MoveDirection.Magnitude > 0 then
                bv.Velocity = cam.CFrame.LookVector * velocidadeGlobal
            else
                bv.Velocity = Vector3.new(0, 0, 0)
            end

            for _, part in pairs(vehicle:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = true
                    part.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.3, 0.5)
                end
            end
            
            hum.Sit = true
            
        elseif not vehicle and flyCarAtivo then
            local root = char and char:FindFirstChild("HumanoidRootPart")
            if root and hum then
                local cam = workspace.CurrentCamera
                
                local bv = root:FindFirstChild("StableBV") or Instance.new("BodyVelocity")
                if not bv.Parent then
                    bv.Name = "StableBV"
                    bv.Parent = root
                end
                bv.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
                
                local bg = root:FindFirstChild("StableBG") or Instance.new("BodyGyro")
                if not bg.Parent then
                    bg.Name = "StableBG"
                    bg.Parent = root
                end
                bg.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
                bg.P = 9e4
                
                local look = cam.CFrame.LookVector
                bg.CFrame = CFrame.new(root.Position, root.Position + Vector3.new(look.X, 0, look.Z))
                
                if hum.MoveDirection.Magnitude > 0 then
                    bv.Velocity = cam.CFrame.LookVector * velocidadeGlobal
                else
                    bv.Velocity = Vector3.new(0, 0, 0)
                end
                
                root.CanCollide = true
            end
        end
    end
end)

-- Loop de Física (Fly normal / Noclip)
RunService.Stepped:Connect(function()
    local char = LocalPlayer.Character
    if not char then return end
    
    -- Bypass de velocidade em tempo real
    local hum = char:FindFirstChild("Humanoid")
    if velocidadeAtivo and hum then
        if hum.WalkSpeed ~= velocidadeGlobal then
            hum.WalkSpeed = velocidadeGlobal
        end
    end
    
    if noclipAtivo then
        for _, p in pairs(char:GetDescendants()) do
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end

    local hrp = char:FindFirstChild("HumanoidRootPart")
    if flyState and hrp and hum then
        hum.PlatformStand = true
        if not hrp:FindFirstChild("FlyLV") then
            FlyAtt = Instance.new("Attachment", hrp); FlyAtt.Name = "FlyAtt"
            FlyLV = Instance.new("LinearVelocity", hrp); FlyLV.Name = "FlyLV"; FlyLV.Attachment0 = FlyAtt; FlyLV.MaxForce = math.huge
            FlyAV = Instance.new("AngularVelocity", hrp); FlyAV.Name = "FlyAV"; FlyAV.Attachment0 = FlyAtt; FlyAV.MaxTorque = math.huge
        end
        local move = hum.MoveDirection
        local cam = workspace.CurrentCamera
        if move.Magnitude > 0 then
            local moveVec = move
            if math.abs(cam.CFrame.LookVector.Y) > 0.1 then
                moveVec = (move + Vector3.new(0, cam.CFrame.LookVector.Y * 1.5, 0)).Unit
            end
            FlyLV.VectorVelocity = moveVec * velocidadeGlobal
        else
            FlyLV.VectorVelocity = Vector3.zero
        end
        FlyAV.AngularVelocity = Vector3.zero
        hrp.CFrame = CFrame.new(hrp.Position, hrp.Position + cam.CFrame.LookVector)
    else
        if hrp and hrp:FindFirstChild("FlyLV") then
            hrp.FlyLV:Destroy(); hrp.FlyAV:Destroy(); hrp.FlyAtt:Destroy()
        end
    end
end)

-- Loop de Visuais (ESP - MELHORADO PARA LONGA DISTÂNCIA)
RunService.Heartbeat:Connect(function()
    -- Bypass adicional de velocidade no Heartbeat
    local char = LocalPlayer.Character
    if char then
        local hum = char:FindFirstChild("Humanoid")
        if velocidadeAtivo and hum then
            if hum.WalkSpeed ~= velocidadeGlobal then
                hum.WalkSpeed = velocidadeGlobal
            end
        end
    end
    
    if espAtivo or espVidaAtivo then
        for _, p in pairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                -- ESP Highlight (visível de longe)
                if espAtivo and not p.Character:FindFirstChild("ESPHighlight") then
                    local h = Instance.new("Highlight", p.Character)
                    h.Name = "ESPHighlight"
                    h.FillColor = Color3.fromRGB(140, 60, 255)
                    h.OutlineColor = Color3.fromRGB(255, 255, 255)
                    h.FillTransparency = 0.5
                    h.OutlineTransparency = 0
                    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop -- VISÍVEL ATRAVÉS DE PAREDES
                end
                
                -- Nome do jogador acima da cabeça (SEMPRE VISÍVEL)
                if espAtivo and p.Character:FindFirstChild("Head") then
                    local head = p.Character.Head
                    local nameTag = head:FindFirstChild("ESPNameTag") or Instance.new("BillboardGui", head)
                    if nameTag.Name ~= "ESPNameTag" then
                        nameTag.Name = "ESPNameTag"
                        nameTag.AlwaysOnTop = true
                        nameTag.Size = UDim2.new(0, 200, 0, 50)
                        nameTag.StudsOffset = Vector3.new(0, 3, 0)
                        nameTag.MaxDistance = math.huge -- VISÍVEL DE QUALQUER DISTÂNCIA
                        
                        local nameLabel = Instance.new("TextLabel", nameTag)
                        nameLabel.Name = "NameLabel"
                        nameLabel.BackgroundTransparency = 1
                        nameLabel.Size = UDim2.new(1, 0, 1, 0)
                        nameLabel.Font = Enum.Font.GothamBold
                        nameLabel.TextSize = 16
                        nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
                        nameLabel.TextStrokeTransparency = 0.5
                        nameLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
                        nameLabel.Text = p.Name
                    end
                end
                
                -- ESP Vida (%)
                if espVidaAtivo and p.Character:FindFirstChild("Head") then
                    local head = p.Character.Head
                    local bbg = head:FindFirstChild("VidaBBG") or Instance.new("BillboardGui", head)
                    if bbg.Name ~= "VidaBBG" then
                        bbg.Name = "VidaBBG"
                        bbg.AlwaysOnTop = true
                        bbg.Size = UDim2.new(0, 100, 0, 25)
                        bbg.StudsOffset = Vector3.new(0, 4.5, 0)
                        bbg.MaxDistance = math.huge -- VISÍVEL DE QUALQUER DISTÂNCIA
                        
                        local t = Instance.new("TextLabel", bbg)
                        t.Name = "Label"
                        t.BackgroundTransparency = 1
                        t.Size = UDim2.new(1, 0, 1, 0)
                        t.Font = Enum.Font.GothamBold
                        t.TextSize = 14
                        t.TextStrokeTransparency = 0.5
                        t.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
                    end
                    local hum = p.Character:FindFirstChild("Humanoid")
                    if hum then
                        bbg.Label.Text = "HP: " .. math.floor(hum.Health) .. "%"
                        bbg.Label.TextColor3 = hum.Health > 50 and Color3.fromRGB(0, 255, 0) or Color3.fromRGB(255, 0, 0)
                    end
                end
            end
        end
    end
end)

-- Pulo Infinito
UIS.JumpRequest:Connect(function()
    if puloInfinitoAtivo and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Humanoid") then
        LocalPlayer.Character.Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

-- Bypass Reaplicado e Manutenção de Estados
LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(0.5) -- Espera o personagem carregar completamente
    
    local hum = char:WaitForChild("Humanoid")
    
    -- Reaplica velocidade se estiver ativa
    if velocidadeAtivo then
        hum.WalkSpeed = velocidadeGlobal
    end
    
    -- Bypass COMPLETO para velocidade (múltiplos métodos)
    hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
        if velocidadeAtivo then
            task.wait()
            hum.WalkSpeed = velocidadeGlobal
        end
    end)
    
    -- Bypass adicional usando Changed
    hum.Changed:Connect(function(property)
        if property == "WalkSpeed" and velocidadeAtivo then
            task.wait()
            hum.WalkSpeed = velocidadeGlobal
        end
    end)
    
    -- Bypass para JumpPower/JumpHeight
    if hum:FindFirstChild("JumpPower") then
        hum:GetPropertyChangedSignal("JumpPower"):Connect(function()
            if puloInfinitoAtivo then
                task.wait()
                hum.JumpPower = 50
            end
        end)
    end
    
    if hum:FindFirstChild("JumpHeight") then
        hum:GetPropertyChangedSignal("JumpHeight"):Connect(function()
            if puloInfinitoAtivo then
                task.wait()
                hum.JumpHeight = 7.2
            end
        end)
    end
    
    -- Loop de segurança para forçar velocidade
    task.spawn(function()
        while char and char.Parent do
            if velocidadeAtivo and hum and hum.Parent then
                if hum.WalkSpeed ~= velocidadeGlobal then
                    hum.WalkSpeed = velocidadeGlobal
                end
            end
            task.wait(0.1)
        end
    end)
    
    -- Reset invisibilidade ao morrer
    invisivelAtivo = false
    ForceCleanupInvis()
    
    print("[CAI HUB] ✓ Personagem respawnado - Funções reativadas!")
end)

Janela:CreateLabel("Cai Hub - Atualizado 2026")
