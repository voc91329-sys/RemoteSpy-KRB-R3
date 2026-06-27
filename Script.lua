--====================================================================
--               REMOTE SPY KRP R3 (REVIVED FROM SIMPLESPY)
--====================================================================

local RemoteSpyKRP = {}
local Blacklist = {"CameraUpdate", "InputUpdate", "MousePosition", "Heartbeat"}
local BlockedRemotes = {}
local ExcludedRemotes = {}

-- 1. Chuyển đổi giá trị thành biến (ValueToVar)
function RemoteSpyKRP:ValueToVar(value, name)
    name = name or "var"
    local typeofValue = typeof(value)
    
    if typeofValue == "string" then
        return string.format("local %s = %q", name, value)
    elseif typeofValue == "number" or typeofValue == "boolean" then
        return string.format("local %s = %s", name, tostring(value))
    elseif typeofValue == "Instance" then
        return string.format("local %s = game:%s", name, value:GetFullName())
    end
    return string.format("local %s = nil -- Kiểu dữ liệu chưa hỗ trợ", name)
end

-- 2. Chuyển đổi bảng thành các biến (TableToVars)
function RemoteSpyKRP:TableToVars(t)
    if typeof(t) ~= "table" then return "" end
    -- Giới hạn tối đa 50 phần tử để bảo vệ thiết bị 2GB RAM không bị tràn bộ nhớ
    if #t > 50 then return "-- Table quá lớn, đã bỏ qua để tránh lag RAM" end
    
    local result = "{\n"
    for k, v in pairs(t) do
        result = result .. string.format("  [%q] = %s,\n", tostring(k), tostring(v))
    end
    result = result .. "}"
    return result
end

-- 3. In giá trị thành chuỗi nhanh (ValueToString)
function RemoteSpyKRP:ValueToString(value)
    if typeof(value) == "table" then
        return "{...} -- Dữ liệu bảng"
    end
    return tostring(value)
end

-- 4. Tạo đoạn mã R2S (ArgsToString)
function RemoteSpyKRP:ArgsToString(method, args)
    if typeof(args) ~= "table" then return "" end
    local strArgs = ""
    for i, v in ipairs(args) do
        strArgs = strArgs .. self:ValueToString(v) .. (i < #args and ", " or "")
    end
    return string.format("game:GetService(\"ReplicatedStorage\").Remote:FireServer(%s)", strArgs)
end

-- 5. Lấy thông tin hàm debug (GetFunctionInfo)
function RemoteSpyKRP:GetFunctionInfo(f)
    if typeof(f) ~= "function" then return "Không phải function" end
    -- Trả về thông tin cơ bản, hạn chế dùng getgc() liên tục để tránh quá tải CPU
    local info = debug.getinfo(f)
    return string.format("Source: %s | Line: %s", tostring(info.source), tostring(info.currentline))
end

-- 6. MÓC NỐI REMOTE CẬP NHẬT MỚI (HookRemote) - Đã tích hợp Replication Lag
function RemoteSpyKRP:HookRemote(remote, callback)
    if not remote or not remote:IsA("RemoteEvent") and not remote:IsA("RemoteFunction") then return end
    
    -- Kiểm tra nếu remote nằm trong danh sách chặn hoặc danh sách loại trừ
    if BlockedRemotes[remote] or ExcludedRemotes[remote] then return end
    for _, bName in pairs(Blacklist) do
        if remote.Name == bName then return end
    end

    -- Sử dụng task.delay để tạo độ trễ Replication Lag, ngăn đứng máy khi game spam gói tin
    task.delay(0.05, function()
        if typeof(callback) == "function" then
            -- Thực thi an toàn bằng pcall để nếu Roblox có đổi cấu trúc cũng không sập script
            pcall(function()
                callback(remote)
            end)
        end
    end)
end

-- 7. Giả lập tín hiệu sự kiện (GetRemoteFiredSignal)
function RemoteSpyKRP:GetRemoteFiredSignal(remote)
    if remote:IsA("RemoteEvent") then
        return remote.OnClientEvent
    end
end

-- 8. Chặn hoàn toàn một Remote (BlockRemote)
function RemoteSpyKRP:BlockRemote(remote)
    if typeof(remote) == "string" then
        table.insert(Blacklist, remote)
    else
        BlockedRemotes[remote] = true
    end
    print("[R3] Đã chặn Remote thành công.")
end

-- 9. Loại trừ Remote khỏi bảng Log (ExcludeRemote)
function RemoteSpyKRP:ExcludeRemote(remote)
    if typeof(remote) == "string" then
        table.insert(Blacklist, remote)
    else
        ExcludedRemotes[remote] = true
    end
end

return RemoteSpyKRP

