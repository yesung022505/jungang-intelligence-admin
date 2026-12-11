'use client';
import { createClient } from '@/lib/supabase/client';
export default function SignOut(){const signOut=async()=>{const supabase=createClient();await supabase.auth.signOut();window.location.href='/login';};return <button className="btn btn-outline" onClick={signOut}>로그아웃</button>}
