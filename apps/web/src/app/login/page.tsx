import Link from 'next/link';
import { OtpSignIn } from '@/components/otp-sign-in';

function safeReturnTo(value: string | undefined) {
  return value && value.startsWith('/') && !value.startsWith('//') ? value : '/clinic';
}

export default async function LoginPage({ searchParams }: { searchParams: Promise<{ returnTo?: string }> }) {
  const params = await searchParams;
  return <main className="auth-access-state"><div className="otp-login-layout"><OtpSignIn returnTo={safeReturnTo(params.returnTo)} /><p className="otp-back"><Link href="/">← Back to PhysioNG</Link></p></div></main>;
}
