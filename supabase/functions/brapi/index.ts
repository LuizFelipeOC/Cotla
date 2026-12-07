// Proxy da brapi: o app chama /functions/v1/brapi/<rota>?<query> e o token fica só aqui no servidor.
const BRAPI_BASE = "https://brapi.dev/api/v2";

Deno.serve(async (req) => {
  if (req.method !== "GET") {
    return new Response("Method not allowed", { status: 405 });
  }

  // O app chama /functions/v1/brapi/tickers?...; aqui sobra só "/tickers".
  const url = new URL(req.url);
  const path = url.pathname.replace(/^.*?\/brapi/, "");

  const upstream = await fetch(`${BRAPI_BASE}${path}${url.search}`, {
    headers: { Authorization: `Bearer ${Deno.env.get("BRAPI_TOKEN")}` },
  });

  // Repassa o status original: o app já trata 401, 403 e 429.
  return new Response(upstream.body, {
    status: upstream.status,
    headers: { "Content-Type": upstream.headers.get("Content-Type") ?? "application/json" },
  });
});
