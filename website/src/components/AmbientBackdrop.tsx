export function AmbientBackdrop() {
  return (
    <div
      aria-hidden="true"
      className="pointer-events-none fixed inset-0 -z-10 overflow-hidden"
    >
      {/* Restrained mint-teal upper wash so frosted glass visibly refracts color */}
      <div
        className="ambient-wash ambient-wash-mint absolute -top-44 left-[36%] h-[680px] w-[1080px] -translate-x-1/2 rounded-full blur-3xl"
        style={{
          background:
            "radial-gradient(ellipse at center, rgba(0, 229, 160, 0.14) 0%, rgba(16, 48, 39, 0.12) 42%, rgba(11, 12, 15, 0) 72%)",
        }}
      />
      {/* Cool teal-slate sheen upper right (gives neutral obsidian glass cool depth) */}
      <div
        className="ambient-wash ambient-wash-teal absolute top-[12%] -right-40 h-[560px] w-[560px] rounded-full blur-3xl"
        style={{
          background:
            "radial-gradient(circle, rgba(56, 118, 122, 0.12) 0%, rgba(11, 12, 15, 0) 68%)",
        }}
      />
      {/* Faint coral bloom mid-left behind Privacy card */}
      <div
        className="ambient-wash ambient-wash-coral absolute top-[46%] -left-48 h-[560px] w-[560px] rounded-full blur-3xl"
        style={{
          background:
            "radial-gradient(circle, rgba(255, 77, 106, 0.09) 0%, rgba(11, 12, 15, 0) 68%)",
        }}
      />
      {/* Faint warm gold bloom lower right behind CFOP/Download section */}
      <div
        className="ambient-wash ambient-wash-amber absolute bottom-[-160px] -right-36 h-[580px] w-[580px] rounded-full blur-3xl"
        style={{
          background:
            "radial-gradient(circle, rgba(245, 197, 24, 0.075) 0%, rgba(11, 12, 15, 0) 68%)",
        }}
      />
      {/* Crisp subtle chronometer grid */}
      <div
        className="absolute inset-0 opacity-[0.032]"
        style={{
          backgroundImage:
            "linear-gradient(to right, #f4f1ea 1px, transparent 1px), linear-gradient(to bottom, #f4f1ea 1px, transparent 1px)",
          backgroundSize: "64px 64px",
        }}
      />
    </div>
  );
}
