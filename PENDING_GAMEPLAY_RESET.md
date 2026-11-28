# Pending gameplay persistence changes

Do not deploy until tested. This preserves the unmerged host implementation from commit cfd7a67721ce1660299e4fe314189d35cebb29eb. Integrate with current main rather than replacing index.html. Reset loadedProgress on open, close and restart; add setInterval(checkProgressGeneration, 5000) during initialization. Test all Phase 0 cases. Full source available at https://github.com/githhcnchejc/School-Game-Website/blob/cfd7a67721ce1660299e4fe314189d35cebb29eb/index.html .

```js
    // Required game progress API: every game sends devhub:load and devhub:save messages
    // to parent, with a requestId and JSON data for saves. No auth tokens enter the iframe.
    let progressPending=false, manualSave=null, loadedProgress=null, generationPollPending=false;
    async function checkProgressGeneration(){
      const loaded=loadedProgress, game=activeGame;
      if(!loaded||loaded.game!==game||generationPollPending||progressPending)return;
      generationPollPending=true;
      try{
        const session=await playerIdentity();
        const rows=await supabaseRequest('/rest/v1/player_profiles?select=save_generation&user_id=eq.'+session.id,'GET',undefined,session.token);
        if(loadedProgress!==loaded||activeGame!==game)return;
        if(session.id!==loaded.userId){loadedProgress=null;restartActiveGame();return;}
        if(!rows.length)throw new Error('Player profile unavailable.');
        const generation=Number(rows[0].save_generation);
        if(generation!==loaded.generation){
          loadedProgress={game,userId:session.id,generation};
          lastProgressSave.delete(game.id);
          finishManualSave('Progress reset by administrator');
          document.getElementById('game-sandbox-iframe').contentWindow.postMessage({type:'devhub:reset',generation},'*');
        }
      }catch(e){console.warn('Progress reset check:',e.message);}
      finally{generationPollPending=false;}
    }
    const lastProgressSave=new Map();
    function progressStatus(text){document.getElementById('progress-save-status').textContent=text;}
    function finishManualSave(text){
      if(manualSave){clearTimeout(manualSave.timer);manualSave=null;}
      document.getElementById('force-progress-save').disabled=false;
      progressStatus(text);
    }
    window.forceProgressSave=function(){
      if(!activeGame||manualSave)return;
      const frame=document.getElementById('game-sandbox-iframe');
      const id=crypto.randomUUID?crypto.randomUUID():String(Date.now())+Math.random();
      manualSave={id,game:activeGame,timer:setTimeout(()=>finishManualSave('Save not confirmed: game did not respond or does not support saving.'),20000)};
      document.getElementById('force-progress-save').disabled=true;
      progressStatus('Saving…');
      frame.contentWindow.postMessage({type:'devhub:force-save',forceId:id},'*');
    };
    window.addEventListener('message',async event=>{
      const iframe=document.getElementById('game-sandbox-iframe'),message=event.data;
      if(!iframe||event.source!==iframe.contentWindow||!activeGame||!message||!['devhub:load','devhub:save','devhub:save-error'].includes(message.type))return;
      if(message.type==='devhub:save-error'){
        if(manualSave&&manualSave.game===activeGame&&manualSave.id===message.forceId)finishManualSave('Save failed: '+String(message.error||'Unknown error').slice(0,200));
        return;
      }
      if(typeof message.requestId!=='string'||message.requestId.length>100)return;
      if(progressPending){
        event.source.postMessage({type:'devhub:result',requestId:message.requestId,ok:false,error:'Another save or load is in progress. Try again.'},'*');
        return;
      }
      if(effectiveLock('games').locked&&!canManageGames())return;
      const game=activeGame,source=event.source;
      progressPending=true;
      const reply=(result)=>{
        if(activeGame!==game||iframe.contentWindow!==source)return;
        source.postMessage({type:'devhub:result',requestId:message.requestId,...result},'*');
        if(message.type==='devhub:save'){
          if(result.ok){
            const stamp=new Date().toLocaleTimeString();
            lastProgressSave.set(game.id,stamp);
            if(!manualSave)progressStatus('Last saved '+stamp);
          }
          if(manualSave&&manualSave.game===game&&manualSave.id===message.forceId)finishManualSave(result.ok?'Last saved '+lastProgressSave.get(game.id):'Save failed: '+(result.error||'Progress was reset'));
        }
      };
      try{
        const session=await playerIdentity();
        if(activeGame!==game)return;
        if(message.type==='devhub:load'){
          const profileRows=await supabaseRequest('/rest/v1/player_profiles?select=save_generation&user_id=eq.'+session.id,'GET',undefined,session.token);
          const rows=await supabaseRequest('/rest/v1/player_game_data?select=progress&user_id=eq.'+session.id+'&game_id=eq.'+encodeURIComponent(game.id),'GET',undefined,session.token);
          if(!profileRows.length)throw new Error('Player profile unavailable.');
          const generation=Number(profileRows[0].save_generation);
          if(activeGame!==game)return;
          loadedProgress={game,userId:session.id,generation};
          reply({ok:true,data:rows[0]?.progress??null,generation});
        }else{
          const serialized=JSON.stringify(message.data);
          if(!serialized||serialized.length>65536)throw new Error('Save data must be valid JSON under 64 KB.');
          if(!loadedProgress||loadedProgress.game!==game||loadedProgress.userId!==session.id)throw new Error('Load progress for this player before saving.');
          if(!Number.isSafeInteger(message.generation))throw new Error('Game must provide its loaded save generation.');
          {
            const saved=await supabaseRequest('/rest/v1/rpc/save_player_game_data','POST',{target_game_id:game.id,target_progress:JSON.parse(serialized),expected_generation:message.generation},session.token);
            if(saved!==true){
              const profileRows=await supabaseRequest('/rest/v1/player_profiles?select=save_generation&user_id=eq.'+session.id,'GET',undefined,session.token);
              if(!profileRows.length)throw new Error('Player profile unavailable.');
              const generation=Number(profileRows[0].save_generation);
              loadedProgress={game,userId:session.id,generation};
              lastProgressSave.delete(game.id);
              reply({ok:false,reset:true,generation});
              return;
            }
          }
          reply({ok:true});
        }
      }catch(e){reply({ok:false,error:e.message});}
      finally{progressPending=false;}
    });



```
