import Image from "next/image";

export default function BrandMark({ size = 32, className = "" }: { size?: number; className?: string }) {
  return (
    <Image
      src="/postie-stamp.webp"
      alt=""
      width={size}
      height={size}
      unoptimized
      aria-hidden="true"
      className={`shrink-0 drop-shadow-[0_1px_1px_rgba(62,37,12,0.42)] ${className}`}
    />
  );
}
