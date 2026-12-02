import { type ClassValue, clsx } from "clsx";
import { twMerge } from "tailwind-merge";

export function classNames(...inputs: ClassValue[]) {
  return twMerge(clsx(inputs));
}

export function mergeProps<T extends object>(...args: T[]): T {
  return Object.assign({}, ...args);
}

export function props<T extends object>(obj: T): T {
  return obj;
}
