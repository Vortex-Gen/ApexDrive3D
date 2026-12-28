const RELEASES_URL = "https://github.com/Vortex-Gen/ApexDrive3D/releases";

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    if (url.pathname === "/version") {
      return Response.json({
        latest_code: 2, latest_version: "2.0",
        changelog: "10-Test Academy, Garage Dyno, Jobs & Friend Rooms",
        download_url: RELEASES_URL
      });
    }
    if (url.pathname === "/ads") {
      return Response.json({
        billboards: [{ title: "APEX TURBO OIL", color: "#142848", accent: "#f2b82e" }]
      });
    }
    if (url.pathname.startsWith("/room/")) {
      const id = env.ROOMS.idFromName(url.pathname.slice(6).replace(/[^a-z0-9_-]/gi, "").slice(0, 24) || "public");
      return env.ROOMS.get(id).fetch(req);
    }
    return new Response("ApexDrive3D Cloud OK", { status: 200 });
  }
};
