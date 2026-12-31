--!strict
--[[
	Radio tua: hidup sejak malam dimulai, dan boleh dimatikan atau dihidupkan kapan saja. Yang baru dihidupkan
	menarik hantunya sebentar; sesudah itu ia terbiasa, jadi satu radio tidak bisa dipakai menahannya terus.
	Yang sudah dimatikan sesekali hidup sendiri. Suaranya di client/RadioRusak.luau.
]]

local CollectionService = game:GetService("CollectionService")

export type Aturan = {
	pancing: number,
	jeda: number,
	keras: number,
	tiap: number,
	sendiri: { number },
	jarakSendiri: { number },
}
export type Kait = {
	prompt: (BasePart, string, string, number) -> ProximityPrompt,
	pasang: (ProximityPrompt, (Player, Vector3) -> ()) -> (),
	dengar: (Vector3, number) -> (),
	dinyalakan: (Player) -> (),
	sendiri: () -> (),
	acak: () -> number,
}
type Satu = {
	part: BasePart,
	prompt: ProximityPrompt,
	nyala: boolean,
	pancingSampai: number,
	pancingLagi: number,
	bunyiLagi: number,
}

local Radio = {}

local semua: { Satu } = {}
local aturan: Aturan
local kait: Kait
local sendiriLagi = math.huge

local function atur(r: Satu, ya: boolean, pancing: boolean)
	local now = os.clock()
	r.nyala = ya
	r.pancingSampai = 0
	if ya and pancing and now > r.pancingLagi then
		r.pancingSampai, r.pancingLagi, r.bunyiLagi = now + aturan.pancing, now + aturan.jeda, now + 1
	end
	r.part:SetAttribute("Nyala", if ya then true else nil)
	r.prompt.ActionText = if ya then "Matikan" else "Nyalakan"
end

local function jadwalkan()
	sendiriLagi = os.clock() + aturan.sendiri[1] + (aturan.sendiri[2] - aturan.sendiri[1]) * kait.acak()
end

function Radio.mulai(a: Aturan, k: Kait)
	aturan, kait = a, k
	for _, x in CollectionService:GetTagged("Radio") do
		if not x:IsA("BasePart") then
			continue
		end
		local p = k.prompt(x, "Nyalakan", "Radio tua", 0)
		local r: Satu = { part = x, prompt = p, nyala = false, pancingSampai = 0, pancingLagi = 0, bunyiLagi = 0 }
		table.insert(semua, r)
		k.pasang(p, function(player)
			atur(r, not r.nyala, true)
			if r.nyala then
				k.dinyalakan(player)
			end
		end)
	end
	jadwalkan()
end

-- Awal malam: semuanya hidup, dan belum ada yang terpancing.
function Radio.ulang()
	for _, r in semua do
		r.pancingLagi = 0
		atur(r, true, false)
	end
	jadwalkan()
end

function Radio.langkah(now: number, pemain: { Vector3 }, tahan: boolean)
	for _, r in semua do
		if r.nyala and now < r.pancingSampai and now > r.bunyiLagi and not tahan then
			r.bunyiLagi = now + aturan.tiap
			kait.dengar(r.part.Position, aturan.keras)
		end
	end
	if now < sendiriLagi or tahan then
		return
	end
	jadwalkan()
	for _, r in semua do
		for _, di in pemain do
			local d = (di - r.part.Position).Magnitude
			if not r.nyala and d > aturan.jarakSendiri[1] and d < aturan.jarakSendiri[2] then
				atur(r, true, true)
				kait.sendiri()
				return
			end
		end
	end
end

return Radio
