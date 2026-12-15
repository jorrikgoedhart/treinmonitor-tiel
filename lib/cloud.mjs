import {createClient} from '@supabase/supabase-js';
const url=process.env.NEXT_PUBLIC_SUPABASE_URL;
const key=process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
export const cloud=url&&key?createClient(url,key):null;
export async function loadState(client,user,initial){const {data,error}=await client.rpc('finance_read',{p_initial:initial});if(error)throw error;return data;}
export async function saveState(client,user,payload,revision){const {data,error}=await client.rpc('finance_write',{p_payload:payload,p_revision:revision});if(error)throw error;return data;}
