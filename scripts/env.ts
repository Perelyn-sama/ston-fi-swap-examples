import { Address, toNano } from '@ton/core';

export const TON_ASSET_ADDRESS =
    process.env.STONFI_TON_ASSET ?? 'EQAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAM9c';

export function envAddress(name: string, fallback?: string): Address {
    const value = process.env[name] ?? fallback;
    if (!value || value === '...') {
        throw new Error(`Missing required address env var ${name}`);
    }

    return Address.parse(value);
}

export function envString(name: string, fallback?: string): string {
    const value = process.env[name] ?? fallback;
    if (!value || value === '...') {
        throw new Error(`Missing required env var ${name}`);
    }

    return value;
}

export function envTon(name: string, fallback: string): bigint {
    return toNano(process.env[name] ?? fallback);
}

export function envBigint(name: string, fallback: string): bigint {
    return BigInt(process.env[name] ?? fallback);
}

export function envNumber(name: string, fallback: string): number {
    return Number(process.env[name] ?? fallback);
}

export function shouldSend(): boolean {
    return process.env.STONFI_SEND === '1';
}
