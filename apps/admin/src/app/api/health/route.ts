import { NextResponse } from 'next/server';

export async function GET() {
  const workerUrl = process.env.CLOUDFLARE_API_BASE_URL || '';
  return NextResponse.json({
    service: 'duo-admin-dashboard',
    status: 'ok',
    workerConfigured: Boolean(workerUrl),
    zeroPlaintextEnforced: true,
    timestamp: Date.now(),
  });
}
