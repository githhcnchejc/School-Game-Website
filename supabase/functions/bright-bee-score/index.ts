import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
const cors={"Access-Control-Allow-Origin":"*","Access-Control-Allow-Headers":"authorization, apikey, content-type","Access-Control-Allow-Methods":"POST, OPTIONS"};
const json=(data:unknown,status=200)=>new Response(JSON.stringify(data),{status,headers:{...cors,"Content-Type":"application/json"}});
const words={easy:["bee","hive","flower","yellow","honey","garden","pollen","buzz"],medium:["bright","practice","spelling","journey","curious","sunshine","wonderful","challenge"],hard:["magnificent","independent","conscientious","extraordinary","pronunciation","determination","accommodation","responsibility"]};
Deno.serve(async req=>{
 if(req.method==="OPTIONS")return new Response("ok",{headers:cors}); if(req.method!=="POST")return json({error:"POST required"},405);
 const url=Deno.env.get("SUPABASE_URL")!,key=Deno.env.get("SUPABASE_ANON_KEY")!,service=Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
 const auth=req.headers.get("Authorization")||""; if(!auth.startsWith("Bearer "))return json({error:"Sign in required"},401);
 const userClient=createClient(url,key,{global:{headers:{Authorization:auth}},auth:{persistSession:false}});
 const admin=createClient(url,service,{auth:{persistSession:false}});
 const {data:{user},error}=await userClient.auth.getUser();if(error||!user)return json({error:"Invalid session"},401);
 try{const b=await req.json();
  if(b.action==="set-name"){const name=String(b.display_name||"").trim();if(name.length<2||name.length>20||/[<>]/.test(name))return json({error:"Display name must be 2–20 safe characters"},400);const {error:pe}=await admin.from("player_profiles").update({nickname:name}).eq("user_id",user.id);if(pe)throw pe;const {error:se}=await admin.from("bright_bee_stats").upsert({user_id:user.id,display_name:name},{onConflict:"user_id"});if(se)throw se;return json({saved:true,display_name:name});}
  if(b.action==="queue-race"){
   const {data:profile}=await admin.from("bright_bee_stats").select("display_name").eq("user_id",user.id).maybeSingle();
   const displayName=String(profile?.display_name||user.email?.split("@")[0]||"Bee Player").slice(0,20);
   const {data:waiting}=await admin.from("bright_bee_races").select("id,room_code").eq("status","waiting").gt("expires_at",new Date().toISOString()).neq("host_user_id",user.id).order("created_at",{ascending:true}).limit(1).maybeSingle();
   let race=waiting;
   if(!race){const room_code=crypto.randomUUID().slice(0,8).toUpperCase();const {data:created,error:createErr}=await admin.from("bright_bee_races").insert({room_code,host_user_id:user.id,status:"waiting"}).select("id,room_code").single();if(createErr)throw createErr;race=created;}
   const {error:joinErr}=await admin.from("bright_bee_race_players").upsert({race_id:race.id,user_id:user.id,display_name:displayName,progress:0},{onConflict:"race_id,user_id"});if(joinErr)throw joinErr;
   const {data:players,error:playersErr}=await admin.from("bright_bee_race_players").select("user_id,display_name,progress,finished_at").eq("race_id",race.id);if(playersErr)throw playersErr;
   return json({race_id:race.id,room_code:race.room_code,players:players||[],status:"waiting",is_host:race.host_user_id===user.id});
  }
  if(b.action==="race-status"){const raceId=String(b.race_id||"");const {data:race,error:raceErr}=await admin.from("bright_bee_races").select("id,status,started_at,host_user_id,phrase_index").eq("id",raceId).maybeSingle();if(raceErr||!race)return json({error:"Race not found"},404);const {data:players,error:playerErr}=await admin.from("bright_bee_race_players").select("user_id,display_name,progress,finished_at").eq("race_id",raceId);if(playerErr)throw playerErr;return json({status:race.status,started_at:race.started_at,host_user_id:race.host_user_id,phrase_index:race.phrase_index,players:players||[]});}if(b.action==="race-progress"){
   const raceId=String(b.race_id||"");const progress=Number(b.progress);if(!raceId||!Number.isFinite(progress)||progress<0||progress>10000)return json({error:"Invalid progress"},400);
   const {data:race,error:raceErr}=await admin.from("bright_bee_races").select("id,status,host_user_id").eq("id",raceId).maybeSingle();if(raceErr||!race)return json({error:"Race not found"},404);
   if(race.status!=="running")return json({error:"Race is not running"},409);
   const {error:updateErr}=await admin.from("bright_bee_race_players").update({progress,finished_at:progress>=10000?new Date().toISOString():null}).eq("race_id",raceId).eq("user_id",user.id);if(updateErr)throw updateErr;
   const {data:players}=await admin.from("bright_bee_race_players").select("user_id,display_name,progress,finished_at").eq("race_id",raceId);
   return json({players:players||[]});
  }
  if(b.action==="start-race"){
   const raceId=String(b.race_id||"");const {data:race,error:raceErr}=await admin.from("bright_bee_races").select("id,status,host_user_id").eq("id",raceId).maybeSingle();if(raceErr||!race)return json({error:"Race not found"},404);
   if(race.host_user_id!==user.id)return json({error:"Only race host can start"},403);
   const {error:startErr}=await admin.from("bright_bee_races").update({status:"running",started_at:new Date().toISOString()}).eq("id",raceId);if(startErr)throw startErr;
   return json({started:true});
  }
  if(["buy-item","equip","unequip","stow","unstow"].includes(b.action)){
   const itemId=String(b.item_id||"").slice(0,80);
   if(!itemId)return json({error:"Missing item"},400);
   const {data:row,error:readErr}=await admin.from("bright_bee_stats").select("coins,inventory,storage,equipped").eq("user_id",user.id).maybeSingle();
   if(readErr)throw readErr;
   const inv=Array.isArray(row?.inventory)?row.inventory:[],store=Array.isArray(row?.storage)?row.storage:[],eq=Array.isArray(row?.equipped)?row.equipped:[];
   let coins=Number(row?.coins||0);
   if(b.action==="buy-item"){
    if(inv.includes(itemId)||store.includes(itemId)||eq.includes(itemId))return json({error:"Already owned",coins,inventory:inv,storage:store,equipped:eq},409);
    const {data:cfg}=await admin.from("bright_bee_config").select("config").eq("id",1).maybeSingle();
    const items=cfg?.config?.shop_items||[];const item=items.find((x:any)=>x.id===itemId);
    if(!item)return json({error:"Shop item not found"},404);
    const price=Math.max(0,Math.floor(Number(item.price)||0));if(coins<price)return json({error:"Not enough coins"},400);
    coins-=price;inv.push(itemId);
   }else{
    const move=String(b.move||b.action||"");
    if(move==="equip"){if(!inv.includes(itemId))return json({error:"Item isn't in inventory"},400);inv.splice(inv.indexOf(itemId),1);eq.push(itemId)}
    else if(move==="unequip"){if(!eq.includes(itemId))return json({error:"Item isn't equipped"},400);eq.splice(eq.indexOf(itemId),1);inv.push(itemId)}
    else if(move==="stow"){if(!inv.includes(itemId))return json({error:"Item isn't in inventory"},400);if(store.length>=20)return json({error:"Storage is full (20 slots max)"},400);inv.splice(inv.indexOf(itemId),1);store.push(itemId)}
    else if(move==="unstow"){if(!store.includes(itemId))return json({error:"Item isn't in storage"},400);store.splice(store.indexOf(itemId),1);inv.push(itemId)}
    else return json({error:"Unknown inventory action"},400);
   }
   const {error:saveErr}=await admin.from("bright_bee_stats").upsert({user_id:user.id,coins,inventory:inv,storage:store,equipped:eq,updated_at:new Date().toISOString()},{onConflict:"user_id"});
   if(saveErr)throw saveErr;return json({coins,inventory:inv,storage:store,equipped:eq,saved:true});
  }
  if(b.action==="submit-practice"){
   if(!Array.isArray(b.answers)||b.answers.length>100)return json({error:"Invalid answer batch"},400);
   let good=0,easy=0,medium=0,hard=0;const {data:profile}=await admin.from('player_profiles').select('nickname').eq('user_id',user.id).maybeSingle();const displayName=String(profile?.nickname||user.email?.split('@')[0]||'Bee Player').slice(0,20);
   for(const a of b.answers){const level=a?.level,word=String(a?.word||"").toLowerCase(),typed=String(a?.typed||"").trim().toLowerCase();if(!["easy","medium","hard"].includes(level)||!(words[level as keyof typeof words] as string[]).includes(word))return json({error:"Unknown word/level"},400);if(typed===word){good++;if(level==="easy")easy++;if(level==="medium")medium++;if(level==="hard")hard++;}}
   const coins=good*5;const {error:up}=await admin.from("bright_bee_stats").upsert({user_id:user.id,display_name,words_correct:0,easy_correct:0,medium_correct:0,hard_correct:0,race_wins:0,coins:0},{onConflict:"user_id",ignoreDuplicates:true});if(up)throw up;
   const {data:old}=await admin.from("bright_bee_stats").select("words_correct,easy_correct,medium_correct,hard_correct,coins").eq("user_id",user.id).single();
   const {error:save}=await admin.from("bright_bee_stats").update({display_name,words_correct:(old?.words_correct||0)+good,easy_correct:(old?.easy_correct||0)+easy,medium_correct:(old?.medium_correct||0)+medium,hard_correct:(old?.hard_correct||0)+hard,coins:(old?.coins||0)+coins,updated_at:new Date().toISOString()}).eq("user_id",user.id);if(save)throw save;
   return json({accepted:good,coins});
  }
  if(b.action==="submit-race"){
   const wpm=Number(b.wpm),accuracy=Number(b.accuracy),typed=Number(b.words_typed),elapsed=Number(b.elapsed_seconds);
   if(!Number.isFinite(wpm)||!Number.isFinite(accuracy)||!Number.isFinite(typed)||!Number.isFinite(elapsed)||wpm<0||wpm>300||accuracy<0||accuracy>100||typed<0||typed>10000||elapsed<5||elapsed>3600||wpm>typed/elapsed*60*1.5+2)return json({error:"Race score failed validation"},400);
   const {error:insert}=await admin.from("bright_bee_race_results").insert({user_id:user.id,wpm,accuracy,words_typed:typed,race_code:String(b.race_code||"solo").slice(0,40)});if(insert)throw insert;
   return json({saved:true});
  }
  if(b.action==="admin-check"){
   const {data:isAdmin,error:adminErr}=await userClient.rpc("check_site_admin_access");
   if(adminErr)return json({error:"Admin check failed"},403);
   return json({is_admin:isAdmin===true});
  }
  if(b.action==="save-config"){
   const {data:isAdmin,error:adminErr}=await userClient.rpc("check_site_admin_access");
   if(adminErr||isAdmin!==true)return json({error:"Admin access required"},403);
   const cfg=b.config;
   if(!cfg||typeof cfg!=="object"||Array.isArray(cfg))return json({error:"Invalid config"},400);
   const safeWords=(level:string)=>Array.isArray(cfg.words?.[level])?cfg.words[level].map((w:any)=>String(w).trim().toLowerCase()).filter((w:string)=>w.length>0&&w.length<=80).slice(0,300):[];
   const words={easy:safeWords("easy"),medium:safeWords("medium"),hard:safeWords("hard")};
   if(!words.easy.length||!words.medium.length||!words.hard.length)return json({error:"Each spelling level needs at least one word"},400);
   const coins=Math.floor(Number(cfg.coins_per_correct)),wpm=Math.floor(Number(cfg.bot_wpm));
   if(!Number.isFinite(coins)||coins<0||coins>1000||!Number.isFinite(wpm)||wpm<10||wpm>250)return json({error:"Coins must be 0–1000 and bot WPM 10–250"},400);
   if(!Array.isArray(cfg.shop_items)||cfg.shop_items.length>100)return json({error:"Shop items must be a JSON array of up to 100 items"},400);
   const shop_items=cfg.shop_items.map((x:any)=>({id:String(x?.id||"").slice(0,80),name:String(x?.name||"").slice(0,100),description:String(x?.description||"").slice(0,240),price:Math.max(0,Math.floor(Number(x?.price)||0))})).filter((x:any)=>x.id&&x.name);
   const announcement=String(cfg.announcement||"").slice(0,1200);
   const clean={words,coins_per_correct:coins,bot_wpm:wpm,shop_items,announcement};
   const {error:saveErr}=await admin.from("bright_bee_config").upsert({id:1,config:clean,updated_at:new Date().toISOString()},{onConflict:"id"});
   if(saveErr)throw saveErr;
   return json({saved:true,config:clean});
  }
  if(b.action==="admin-list"){
   const {data:isAdmin,error:adminErr}=await userClient.rpc("check_site_admin_access");if(adminErr||isAdmin!==true)return json({error:"Admin access required"},403);
   const {data,error:readErr}=await admin.from("bright_bee_stats").select("user_id,words_correct,easy_correct,medium_correct,hard_correct,race_wins,coins,updated_at").order("words_correct",{ascending:false}).limit(500);if(readErr)throw readErr;
   return json({players:data||[]});
  }
  return json({error:"Unknown action"},400);
 }catch(e){console.error(e);return json({error:"Server request failed"},500);}
});
