-- Inofficial Binance Extension (www.binance.com) for MoneyMoney
-- Fetches balances from Binance API and returns them as securities
--
-- Username: Binance API Key
-- Password: Binance API Secret
--
-- Copyright (c) 2017 Johannes Heck
--
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this software and associated documentation files (the "Software"), to deal
-- in the Software without restriction, including without limitation the rights
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
-- copies of the Software, and to permit persons to whom the Software is
-- furnished to do so, subject to the following conditions:
--
-- The above copyright notice and this permission notice shall be included in all
-- copies or substantial portions of the Software.
--
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
-- SOFTWARE.

WebBanking {
  version     = 1.4,
  url         = "https://api.binance.com/api",
  description = "Fetch balances from Binance API and list them as securities",
  services    = { "Binance Account" },
}

local apiKey
local apiSecret
local balances
local currency

-- CoinGecko coin ids per Binance asset symbol; unmapped assets get price 0.
local coingeckoIds = {
  BTC  = "bitcoin",
  ETH  = "ethereum",
  BNB  = "binancecoin",
  ATOM = "cosmos",
  XRP  = "ripple",
  ADA  = "cardano",
  SOL  = "solana",
  DOT  = "polkadot",
  DOGE = "dogecoin",
  LTC  = "litecoin",
  BCH  = "bitcoin-cash",
  LINK = "chainlink",
  AVAX = "avalanche-2",
  TRX  = "tron",
  XLM  = "stellar",
  UNI  = "uniswap",
  USDT = "tether",
  USDC = "usd-coin"
}

function SupportsBank (protocol, bankCode)
  return protocol == ProtocolWebBanking and bankCode == "Binance Account"
end

function InitializeSession (protocol, bankCode, username, username2, password, username3)
  apiKey = username
  apiSecret = password
  currency = "EUR"

  -- Validate credentials now, so a 401 yields a readable message instead of
  -- MoneyMoney's raw HTTP status text ("Unauthorized").
  local ok, err = pcall(queryPrivate, "account")
  if not ok then
    if string.find(tostring(err), "nauthorized") or string.find(tostring(err), "401") then
      return "Binance hat den API-Key abgelehnt (HTTP 401). Der Key ist ungültig, abgelaufen oder hat keine Leseberechtigung. Bitte auf binance.com unter Account → API Management einen neuen Read-Only-Key erstellen und API-Key/Secret in den MoneyMoney-Kontoeinstellungen aktualisieren."
    end
    error(err)
  end
end

function ListAccounts (knownAccounts)
  local account = {
    name = market,
    accountNumber = "Binance Account",
    currency = currency,
    portfolio = true,
    type = "AccountTypePortfolio"
  }

  return {account}
end

function RefreshAccount (account, since)
  balances = queryPrivate("account")["balances"]
  mergeEarnings()
  local eurPrices = queryCoinGecko(coingeckoIdList())

  local s = {}
  for key, value in pairs(balances) do
    if tonumber(value["free"]) > 0 then
      s[#s+1] = {
        name = value["asset"],
        market = market,
        currency = nil,
        quantity = value["free"],
        price = priceForAsset(value["asset"], eurPrices),
      }
    end
  end

  return {securities = s}
end

function priceForAsset(asset, eurPrices)
  if asset == "EUR" then
    return 1
  end
  local id = coingeckoIds[asset]
  if id and eurPrices[id] then
    return eurPrices[id]["eur"]
  end
  return 0
end

function mergeEarnings()
  for ldKey, ldValue in pairs(balances) do
    if string.sub(ldValue["asset"], 1, 2) == "LD" then
      asset = string.sub(ldValue["asset"], 3, string.len(ldValue["asset"]))
      for assetKey, assetValue in pairs(balances) do
        if assetValue["asset"] == asset then
          balances[assetKey]["free"] = tonumber(assetValue["free"]) + tonumber(ldValue["free"])
          balances[assetKey]["locked"] = tonumber(assetValue["locked"]) + tonumber(ldValue["locked"])
          balances[ldKey] = nil
        end
      end
      if balances[ldKey] ~= nil then
        ldValue["asset"] = asset
      end
    end
  end
end

function coingeckoIdList()
  local ids = ""
  for key, value in pairs(balances) do
    local id = coingeckoIds[value["asset"]]
    if tonumber(value["free"]) > 0 and id then
      ids = ids .. id .. ','
    end
  end
  return ids
end

function EndSession ()
end

function bin2hex(s)
 return (s:gsub(".", function (byte)
   return string.format("%02x", string.byte(byte))
 end))
end

function queryPrivate(method)
  local path = string.format("/%s/%s", "v3", method)
  local timestamp = string.format("%d", math.floor(MM.time() * 1000))
  local params = "timestamp=" .. timestamp
  local apiSign = MM.hmac256(apiSecret, params)

  local headers = {}
  headers["X-MBX-APIKEY"] = apiKey

  connection = Connection()
  content = connection:request("GET", url .. path .. "?" .. params .. "&signature=" .. bin2hex(apiSign), nil, nil, headers)

  json = JSON(content)

  return json:dictionary()
end

function queryCoinGecko(ids)
  connection = Connection()
  content = connection:request("GET", "https://api.coingecko.com/api/v3/simple/price?ids=" .. ids .. "&vs_currencies=eur")
  json = JSON(content)

  return json:dictionary()
end
