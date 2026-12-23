/* Pure schedule operations shared by the dashboard and Node tests. Times are Paris wall-clock minutes. */
(function (root, factory) {
  const api = factory();
  if (typeof module !== "undefined" && module.exports) module.exports = api;
  else root.FocusPlanner = api;
})(typeof globalThis !== "undefined" ? globalThis : this, function () {
  const END_OF_DAY = 1500; // 01:00 the following morning
  const minute = (value) => {
    if (!/^\d{2}:\d{2}$/.test(value || "")) return NaN;
    const [h, m] = value.split(":").map(Number);
    return h * 60 + m <= END_OF_DAY && m < 60 ? h * 60 + m : NaN;
  };
  const clock = (n) => `${String(Math.floor(n / 60)).padStart(2, "0")}:${String(n % 60).padStart(2, "0")}`;
  const dateOK = (s) => /^\d{4}-\d{2}-\d{2}$/.test(s || "") && !Number.isNaN(Date.parse(s)) && new Date(s).toISOString().slice(0,10) === s;
  const addDay = (s, n = 1) => new Date(Date.parse(s + "T12:00:00Z") + n * 86400000).toISOString().slice(0, 10);
  // The study day rolls over at 01:00 Paris time, not midnight.
  const studyDay = (date, minutes) => minutes < 60 ? addDay(date, -1) : date;
  const studyMinute = minutes => minutes < 60 ? minutes + 1440 : minutes;
  const actualSlot = (date, minutes) => ({date: minutes >= 1440 ? addDay(date) : date, start:clock(minutes % 1440)});
  const empty = () => ({ overrides: {}, backlog: {} });
  const copy = (state) => ({ overrides: { ...(state?.overrides || {}) }, backlog: { ...(state?.backlog || {}) } });
  function blocks(base, state) {
    return base.flatMap(day => day.blocks.map(b => ({ ...b, date:day.date, ...(state?.overrides?.[b.id] || {}), backlog: state?.backlog?.[b.id] || null })))
      .sort((a,b) => a.date.localeCompare(b.date) || minute(a.start) - minute(b.start));
  }
  function days(base,state) {
    const result = new Map(base.map(day => [day.date, {...day, blocks:[]} ]));
    for (const b of blocks(base,state)) {
      if (!result.has(b.date)) result.set(b.date,{date:b.date,phase:"Backlog review",blocks:[]});
      result.get(b.date).blocks.push(b);
    }
    return [...result.values()].sort((a,b)=>a.date.localeCompare(b.date));
  }
  const fail = reason => ({ok:false,reason});
  function extend(base,state,id,extra,today,nowMinute,progress={}) {
    if (![15,30,60].includes(extra)) return fail("Choose 15, 30 or 60 minutes.");
    const list = blocks(base,state).filter(b=>b.date===today && !b.backlog);
    const index = list.findIndex(b=>b.id===id);
    if (index<0 || list[index].noCheck || progress[id]==="done") return fail("Only unfinished study sessions scheduled today can be extended.");
    const b=list[index], oldEnd=minute(b.end), start=minute(b.start), past=oldEnd<=nowMinute;
    // Do not move an already-started later session or overwrite historical work.
    if (past && list.slice(index+1).some(l=>minute(l.start)<=nowMinute)) return fail("A later session has already started. Add the remaining work to backlog instead.");
    const newEnd=Math.max(oldEnd,past?nowMinute:oldEnd)+extra, delta=newEnd-oldEnd;
    const later=list.slice(index+1);
    const anchorIndex=later.findIndex(l=>l.noCheck||progress[l.id]==="done"||minute(l.start)<=nowMinute);
    const movable=anchorIndex<0?later:later.slice(0,anchorIndex);
    const ceiling=anchorIndex<0?END_OF_DAY:minute(later[anchorIndex].start);
    if (newEnd>ceiling || newEnd<=start) return fail(anchorIndex<0?"Not enough time before the 1:00 AM cutoff. Add the remainder to backlog.":"This extension would overlap a fixed or already-started session. Add the remainder to backlog.");
    const next=copy(state), shifted=[], deferred=[];
    next.overrides[id]={date:today,start:b.start,end:clock(newEnd)};
    for (const l of movable) {
      const a=minute(l.start), e=minute(l.end);
      if (e+delta>ceiling) {
        next.backlog[l.id]={minutes:e-a,reason:"Overflow after an extension"};
        deferred.push(l.id);
      } else {
        next.overrides[l.id]={date:today,start:clock(a+delta),end:clock(e+delta)};
        shifted.push(l.id);
      }
    }
    return {ok:true,state:next,shifted,deferred,end:clock(newEnd)};
  }
  function defer(base,state,id,remaining,progress={}) {
    const b=blocks(base,state).find(x=>x.id===id);
    if (!b || b.noCheck || progress[id]==="done") return fail("This session cannot be added to backlog.");
    if (!Number.isInteger(remaining)||remaining<5||remaining>720) return fail("Enter remaining study time between 5 and 720 minutes.");
    const next=copy(state);
    next.backlog[id]={minutes:remaining,reason:"Deferred for later study"};
    return {ok:true,state:next};
  }
  function scheduleBacklog(base,state,id,date,start,today,nowMinute) {
    const b=blocks(base,state).find(x=>x.id===id), picked=minute(start);
    if (!b?.backlog) return fail("This session is not in backlog.");
    if (!dateOK(date)||!Number.isInteger(picked)||picked>=1440) return fail("Choose a valid date and time.");
    date=studyDay(date,picked);
    const a=studyMinute(picked);
    if (date<today||(date===today&&a<nowMinute)) return fail("Choose a time in the future.");
    const end=a+b.backlog.minutes;
    if (end>END_OF_DAY) return fail("This session would finish after 1:00 AM. Choose an earlier time or a later date.");
    const clash=blocks(base,state).find(l=>l.date===date&&!l.backlog&&l.id!==id&&a<minute(l.end)&&end>minute(l.start));
    if (clash) return fail(`That time overlaps ${clash.title}. Choose another slot.`);
    const next=copy(state);
    next.overrides[id]={date,start:clock(a),end:clock(end)};
    delete next.backlog[id];
    return {ok:true,state:next,end:clock(end)};
  }
  function suggest(base,state,id,today,nowMinute) {
    const b=blocks(base,state).find(x=>x.id===id);
    if (!b?.backlog) return {date:today,start:"09:00"};
    const all=blocks(base,state).filter(x=>!x.backlog);
    // Suggest an after-plan slot, leaving at least 30 minutes as a buffer. Never silently fill existing breaks.
    for(let i=0;i<60;i++) {
      const date=addDay(today,i), agenda=all.filter(x=>x.date===date);
      const latest=agenda.length?Math.max(...agenda.map(x=>minute(x.end)))+30:540;
      const a=Math.ceil(Math.max(latest,i===0?nowMinute+5:540)/15)*15;
      if(a+b.backlog.minutes<=1350) return {date,start:clock(a)};
    }
    return {date:addDay(today),start:"09:00"};
  }
  return {empty,copy,blocks,days,minute,clock,addDay,studyDay,studyMinute,actualSlot,extend,defer,scheduleBacklog,suggest};
});
