import type { Locale } from "@/content/types";
import { en } from "./en";
import { ro, type Dict } from "./ro";
import { ru } from "./ru";

const DICTS: Record<Locale, Dict> = { ro, ru, en };
export const getDict = (locale: Locale): Dict => DICTS[locale];
export type { Dict };
