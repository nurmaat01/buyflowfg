import * as React from "react";
import { Slot } from "@radix-ui/react-slot";
import { classNames, mergeProps, props } from "./utils";

interface ButtonProps extends React.ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: "primary" | "secondary" | "outline" | "ghost" | "danger";
  size?: "sm" | "md" | "lg";
  asChild?: boolean;
}

export function Button({ className, variant = "primary", size = "md", asChild = false, ...props }: ButtonProps) {
  const Comp = asChild ? Slot : "button";

  const variants = {
    primary: "bg-primary text-primary-foreground hover:bg-primary/90",
    secondary: "bg-neutral-200 text-neutral-900 hover:bg-neutral-300",
    outline: "border border-neutral-200 bg-transparent hover:bg-neutral-100",
    ghost: "hover:bg-neutral-100",
    danger: "bg-red-600 text-white hover:bg-red-700",
  };

  const sizes = {
    sm: "px-3 py-1.5 text-sm",
    md: "px-4 py-2 text-sm",
    lg: "px-6 py-3 text-base",
  };

  return (
    <Comp
      {...props}
      className={classNames(
        "inline-flex items-center justify-center rounded-md font-medium transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 disabled:pointer-events-none disabled:opacity-50",
        variants[variant],
        sizes[size],
        className
      )}
    />
  );
}
