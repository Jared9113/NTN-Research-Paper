function rr_tables(dirn)
% Every table and the numerical ledger, generated only from results.mat.
% Earlier (paper) values are read from the original .mat files, never typed in.
A = load(fullfile(dirn,'results.mat')); R1 = A.R1; R4 = A.R4; R5 = A.R5; R6 = A.R6; mn = rr_metric_names();
L = cell(0,10); curT = ''; curH = {}; fid = fopen(fullfile(dirn,'tables.md'),'w'); rep = fileparts(fileparts(mfilename('fullpath')));
DU = {'30','60','120','180','300','600','862p1'};
fprintf(fid,'# Generated tables (from results.mat)\n\nValues are mean +- 95%% half-width (1.96 s/sqrt N), N = %d runs, seed base %d. pp = percentage points.\n', R1.dur_600.N, R1.dur_600.base);

H('VI/VII','Success vs pass duration');
S = {'FRS2','FRS3','Zone','Threshold','DAARS','FRS4','FRS5'}; hdr([{'Duration (s)'} S {'FRS-mix'}]);
for d = DU, R = R1.(['dur_' d{1}]); row(num2str(R.cfg.dur), [cellfun(@(s) v(R,s,'succ'),S,'Uni',0) {v(A.R2.(['mix_' d{1}]),'FRS-mix','succ')}]); end
H('VI/VII slots','Slots per generated message vs duration'); hdr([{'Duration (s)'} S {'FRS-mix'}]);
for d = DU, R = R1.(['dur_' d{1}]); row(num2str(R.cfg.dur), [cellfun(@(s) v(R,s,'slots_per_gen',1,3),S,'Uni',0) {v(A.R2.(['mix_' d{1}]),'FRS-mix','slots_per_gen',1,3)}]); end
H('VI/VII delay','Mean delay vs duration (s, old 0.1 s definition)'); hdr([{'Duration (s)'} S(1:5)]);
for d = DU, R = R1.(['dur_' d{1}]); row(num2str(R.cfg.dur), cellfun(@(s) v(R,s,'delay_old'),S(1:5),'Uni',0)); end
H('VI/VII reps','Mean repetitions of successful messages vs duration'); hdr([{'Duration (s)'} S(1:5)]);
for d = DU, R = R1.(['dur_' d{1}]); row(num2str(R.cfg.dur), cellfun(@(s) v(R,s,'reps_succ',1,3),S(1:5),'Uni',0)); end
o = load(fullfile(rep,'experiment12_duration_sweep_results.mat'));
H('VI/VII change','New minus previous (paper) success, pp. Previous full pass was run at 865.2 s'); hdr([{'Duration (s)'} S(1:5)]);
for i = 1:7, R = R1.(['dur_' DU{i}]); c = cell(1,5); for j = 1:5, c{j} = sprintf('%+.2f', 100*(mu(R,S{j},'succ') - mean(o.succ_all(i,j,:)))); end, raw(num2str(R.cfg.dur), c); end

H('Pre-specified tests','Paired success differences, Holm-adjusted over all 12');
hdr({'Duration (s)','Comparison','Difference (pp)','t','p','p (Holm)','Significant at 5%'}); yn = {'no','yes'};
for s = A.stats.prespecified
    raw(num2str(s.dur), {[s.a ' - ' s.b], pd(s), sprintf('%.2f',s.t), sprintf('%.2g',s.p), sprintf('%.2g',s.p_holm), yn{1+(s.p_holm<0.05)}});
    led(num2str(s.dur), [s.a ' - ' s.b], s.diff, s.ci); led(num2str(s.dur), [s.a ' - ' s.b ' p_holm'], s.p_holm, NaN);
end

H('VI/VII paired','Exploratory paired differences at every duration (pp, not multiplicity-corrected)'); hdr({'Duration (s)','DAARS - FRS2','DAARS - FRS3','DAARS - Threshold','Threshold - FRS2','DAARS - FRS4'});
for d = DU, R = R1.(['dur_' d{1}]); row(num2str(R.cfg.dur), {p2(R,'DAARS','FRS2'),p2(R,'DAARS','FRS3'),p2(R,'DAARS','Threshold'),p2(R,'Threshold','FRS2'),p2(R,'DAARS','FRS4')}); end

six = {'FRS2','FRS3','Zone','HARQ','Threshold','DAARS','FRS4','FRS5'}; R = R1.dur_600;
H('XII','All schemes at 600 s'); hdr({'Scheme','Success','Paging','Registration','Reps (successful)','Slots/generated','Util (%)','Generated','Scheduled'});
for s = six, row(s{1}, {v(R,s{1},'succ'),v(R,s{1},'succ_pag'),v(R,s{1},'succ_reg'),v(R,s{1},'reps_succ',1,3),v(R,s{1},'slots_per_gen',1,3),v(R,s{1},'util',100,2),v(R,s{1},'n_gen',1,1),v(R,s{1},'n_sched',1,1)}); end
H('XII delay','Delay at 600 s, all messages (s). 0.1 s scheduling grid, superseded by R3 XII'); hdr({'Scheme','Old mean','Old p95','1 ms mean','1 ms median','1 ms p95','Net mean','Net median','Net p95'});
for s = six, row(s{1}, cellfun(@(m) v(R,s{1},m,1,4), {'delay_old','p95_old','delay_ms','med_ms','p95_ms','delay_net','med_net','p95_net'},'Uni',0)); end
R = R1.dur_30; H('Per type 30 s','Success by message type at 30 s'); hdr({'Scheme','Both','Paging','Registration'});
for s = six([1 2 3 5 6 7 8]), row(s{1}, {v(R,s{1},'succ'),v(R,s{1},'succ_pag'),v(R,s{1},'succ_reg')}); end
R = R1.dur_600; H('XIII','Resource efficiency at 600 s'); hdr({'Scheme','Old: success / mean reps of successful','New: success / slots per generated'});
for s = six, a = mu(R,s{1},'succ')/mu(R,s{1},'reps_succ'); b = mu(R,s{1},'succ')/mu(R,s{1},'slots_per_gen'); raw(s{1},{sprintf('%.3f',a),sprintf('%.3f',b)}); led(s{1},'RE old',a,NaN); led(s{1},'RE new',b,NaN); end

if any(strcmp(R1.dur_600.names,'FRS2 orig-order'))
H('Tie-break','FIFO (paper) minus original code order (UE index)'); hdr({'Case','Success diff (pp)','Old-delay diff (ms)'});
for d = DU([1 6 7]), for s = {'FRS2','FRS3','Threshold','DAARS'}, R = R1.(['dur_' d{1}]); tie([s{1} ' ' d{1} ' s'],R,s{1}); end, end
for s = {'FRS2','DAARS'}, tie([s{1} ' 30/min load'],R1.load_8,s{1}); end
end

R = R1.perscale; H('XI','PER scale'); hdr({'Scale','FRS2','DAARS','DAARS - FRS2 (pp)','Threshold','FRS3','FRS4','FRS5'});
for x = {'x0.5','x1.0','x1.5'}, row(x{1}, {v(R,['FRS2 ' x{1}],'succ'),v(R,['DAARS ' x{1}],'succ'),p2(R,['DAARS ' x{1}],['FRS2 ' x{1}]),v(R,['Threshold ' x{1}],'succ'),v(R,['FRS3 ' x{1}],'succ'),v(R,['FRS4 ' x{1}],'succ'),v(R,['FRS5 ' x{1}],'succ')}); end

R = R1.ablation; H('Fig. 11','Ablation at 600 s'); hdr({'Variant','Success','Minus FRS2 (pp)','Reps (successful)','Slots/generated'});
for s = {'FRS1','FRS2','Doppler-only','Priority-only (no Doppler)','Doppler+Priority','Full DAARS'}, row(s{1}, {v(R,s{1},'succ'),p2(R,s{1},'FRS2'),v(R,s{1},'reps_succ',1,3),v(R,s{1},'slots_per_gen',1,3)}); end
hdr({'Step','Difference (pp)','t','p'});
for c = {'Doppler+Priority','Doppler-only';'Doppler+Priority','Priority-only (no Doppler)';'Full DAARS','Doppler+Priority'}', s = rr_paired(R,c{1},R,c{2},'succ'); raw([c{1} ' - ' c{2}],{pd(s),sprintf('%.2f',s.t),sprintf('%.2g',s.p)}); led([c{1} ' - ' c{2}],'diff',s.diff,s.ci); end

for T = {'600','VIII';'30','IX'}'
    R = R1.(['trem_' T{1}]); H(T{2},['Trem prediction error at ' T{1} ' s']); hdr({'+-L (s)','Success','Minus L=0 (pp)','Reps (successful)','Minus FRS3 (pp)','Minus Threshold (pp)'});
    for l = [0 1 5 10 30], s = sprintf('DAARS L=%d',l); row(num2str(l), {v(R,s,'succ'),p2(R,s,'DAARS L=0'),v(R,s,'reps_succ',1,3),p2(R,s,'FRS3'),p2(R,s,'Threshold')}); end
end

H('Fig. 7','Load sweep (registration rate 1/300 s as in the original)'); hdr({'Paging /UE/min','FRS2 util %','DAARS util %','FRS2 success','DAARS success','DAARS - FRS2 (pp)','FRS3 success','FRS4 success','FRS5 success','DAARS old delay (s)'});
for k = 1:8, R = R1.(sprintf('load_%d',k)); row(sprintf('%.2f',60*R.cfg.lam_p), {v(R,'FRS2','util',100,2),v(R,'DAARS','util',100,2),v(R,'FRS2','succ'),v(R,'DAARS','succ'),p2(R,'DAARS','FRS2'),v(R,'FRS3','succ'),v(R,'FRS4','succ'),v(R,'FRS5','succ'),v(R,'DAARS','delay_old',1,4)}); end

R = R1.dur_600; E = cat(3,R.aux.edge); nc = [R.aux.nUE_center];
H('Fig. 9',sprintf('Centre (<15 km) vs edge (35-50 km); %d of %d runs have no centre UE',sum(nc==0),R.N)); hdr({'Scheme','Centre, runs without centre UE counted as 0 (original)','Centre (corrected)','Edge','Edge - centre (pp)','Centre, paging only','Edge, paging only'});
for s = {'FRS2','DAARS'}
    i = strcmp(R.names,s{1}); e = squeeze(E(i,:,:))'; c = e(:,1)./e(:,2); g = e(:,3)./e(:,4); c0 = e(:,1)./max(1,e(:,2)); x = g-c;
    row(s{1}, {cv(c0),cv(c),cv(g),sprintf('%+.2f +- %.2f',100*nanmean(x),100*hw(x)),cv(e(:,5)./e(:,6)),cv(e(:,7)./e(:,8))});
end

H('R2 budget','DAARS against budget-matched FRS'); hdr({'Duration (s)','Mix','q (share at higher N)','q if forced to 3/4','Slot difference','DAARS - mix (pp)','t','Paging only (pp)','Registration only (pp)','Threshold - mix (pp)'});
for b = A.stats.budget, raw(num2str(b.dur), {sprintf('%d/%d',b.n,b.n+1),sprintf('%.3f',b.q),sprintf('%.3f',b.q34),sprintf('%+.4f +- %.4f',b.slots.diff,b.slots.ci),pd(b.succ),sprintf('%.2f',b.succ.t),pd(b.pag),pd(b.reg),pd(b.thr)}); led(num2str(b.dur),'q',b.q,NaN); led(num2str(b.dur),'DAARS - mix',b.succ.diff,b.succ.ci); end

AR = [100 400 800]; pk = {'s=0km run','s=1km run','s=1km step','s=10km run','s=10km step','s=50km run','s=50km step'};
for a = AR
    R = R4.(sprintf('pos_%dkm',a)); H(sprintf('R4 %d km',a),sprintf('Position error, %d km area. "run" = one error per UE per run, "step" = new error every step',a));
    hdr({'sigma','DAARS','Loss vs exact (pp)','DAARS reps','DAARS slots/gen','Threshold','Loss vs exact (pp)','Pre-comp FRS2','Pre-comp FRS3','Pre-comp FRS2 - DAARS (pp)'});
    for p = pk, t = p{1}; row(t, {v(R,['DAARS ' t],'succ'),p2(R,['DAARS ' t],['DAARS ' pk{1}]),v(R,['DAARS ' t],'reps_succ',1,3),v(R,['DAARS ' t],'slots_per_gen',1,3),v(R,['Threshold ' t],'succ'),p2(R,['Threshold ' t],['Threshold ' pk{1}]),v(R,['FRS2-precomp ' t],'succ'),v(R,['FRS3-precomp ' t],'succ'),p2(R,['FRS2-precomp ' t],['DAARS ' t])}); end
    row('no pre-comp', {'','','','','','',v(R,'FRS2','succ'),v(R,'FRS3','succ'),''});
    Q = sum(cat(4,R.aux.conf),4); key = R.aux(1).conf_key; cn = {'Clean','Moderate','Severe','Critical'};
    fprintf(fid,'\nConfusion matrices (%% of linked UE-steps in each true category; rows true, columns perceived):\n'); hdr([{'sigma','True'} cn]);
    for k = 1:size(Q,3), for i = 1:4
        if sum(Q(i,:,k)) == 0, continue; end
        z = 100*Q(i,:,k)/sum(Q(i,:,k)); raw(key{k}, [cn(i) arrayfun(@(x) sprintf('%.2f',x),z,'Uni',0)]);
        for j = 1:4, led([key{k} ' true ' cn{i}],['perceived ' cn{j} ' %'],z(j),NaN); end
    end, end
end

R = R5.attrib; H('R5.1','Doppler x fading'); hdr({'Scheme','Both on','Fading off','Doppler off','Both off','Loss from Doppler, fading on (pp)','Loss from Doppler, fading off (pp)','Loss from fading, Doppler on (pp)','Loss from fading, Doppler off (pp)'});
for s = {'FRS2','FRS3','DAARS'}, q = @(x) [s{1} ' ' x]; row(s{1}, {v(R,q('D1 F1'),'succ'),v(R,q('D1 F0'),'succ'),v(R,q('D0 F1'),'succ'),v(R,q('D0 F0'),'succ'),p2(R,q('D0 F1'),q('D1 F1')),p2(R,q('D0 F0'),q('D1 F0')),p2(R,q('D1 F0'),q('D1 F1')),p2(R,q('D0 F0'),q('D0 F1'))}); end
sens('R5.2','Eb/N0 (dB)',R5.ebn0,{'EbN0=6','EbN0=8','EbN0=10','EbN0=12'});
sens('R5.3','Rician K (dB)',R5.rician,{'K=3','K=7','K=10'});
sens('R5.4','Subcarrier spacing',R5.scs,{'15kHz','30kHz fixed-kHz cats','30kHz rescaled cats'});
R = R5.indep; H('R5.5','Same fade vs independent fades per repetition'); hdr({'Scheme','Same fade','Independent fades','Gain (pp)'});
for s = {'FRS2','FRS3'}, row(s{1}, {v(R,[s{1} ' same fade'],'succ'),v(R,[s{1} ' independent fades'],'succ'),p2(R,[s{1} ' independent fades'],[s{1} ' same fade'])}); end

cs = {'FRS2','FRS3','Threshold','DAARS'}; hs = {'',' hold=10 s=0',' hold=30 s=0',' hold=90 s=0',' hold=10 s=500',' hold=30 s=500',' hold=90 s=500'};
for a = AR
    k = sprintf('hold_%dkm',a); R = R6.(k); H(sprintf('XIV/XV %d km',a),sprintf('Hold rule, %d km area (s = error of the residual used for the hold decision, Hz)',a));
    hdr({'Scheme','Success','Gain over same scheme, no hold (pp)','Reps (successful)','Slots/gen','Util (%)','Gap to FRS line N=2..5 (pp)','Gap to line through N=2,3 only (pp)','Held (%)','Mean delay 1 ms (s)','p95 1 ms (s)','Mean delay old (s)','p95 old (s)'});
    nm = {}; for c = cs, nm = [nm strcat(c{1},hs)]; end %#ok<AGROW>
    for n = [nm {'FRS4','FRS5'}]
        s = n{1}; b = strtok(s,' '); g = A.stats.gap.(k)(:,strcmp(R.names,s)); g2 = A.stats.gap23.(k)(:,strcmp(R.names,s)); w = '-'; if ~strcmp(s,b), w = p2(R,s,b); end
        row(s, {v(R,s,'succ'),w,v(R,s,'reps_succ',1,3),v(R,s,'slots_per_gen',1,3),v(R,s,'util',100,2),gp(g),gp(g2),v(R,s,'frac_held',100,2),v(R,s,'delay_ms',1,4),v(R,s,'p95_ms',1,3),v(R,s,'delay_old',1,4),v(R,s,'p95_old',1,3)});
    end
end
H('R6 key','Is it the hold or the tiering? 90 s exact hold'); hdr({'Area (km)','FRS2 gain','FRS3 gain','Threshold gain','DAARS gain','DAARS gain - FRS3 gain','DAARS+hold - FRS3+hold (success, pp)','DAARS+hold - FRS3+hold (slots/gen)'});
for a = AR(2:3), R = R6.(sprintf('hold_%dkm',a)); h = hs{4}; iv = @(n) R.V(:,strcmp(R.names,n),1); dd = (iv(['DAARS' h])-iv('DAARS'))-(iv(['FRS3' h])-iv('FRS3')); w = rr_paired(R,['DAARS' h],R,['FRS3' h],'slots_per_gen');
    row(num2str(a), [cellfun(@(c) p2(R,[c h],c),cs,'Uni',0) {sprintf('%+.2f +- %.2f',100*mean(dd),100*hw(dd)), p2(R,['DAARS' h],['FRS3' h]), sprintf('%+.3f +- %.3f',w.diff,w.ci)}]); end
H('Category shares','Share of linked UE-steps (%)'); hdr({'Area (km)','Clean','Moderate','Severe','Critical'});
for a = AR, R = R6.(sprintf('hold_%dkm',a)); c = cat(1,R.aux.cat); c = 100*c./sum(c,2); row(num2str(a), arrayfun(@(j) sprintf('%.2f +- %.2f',mean(c(:,j)),hw(c(:,j))),1:4,'Uni',0)); end
% R3: every delay on the 1 ms scheduling grid
R3 = A.R3; dm = {'delay_ms','med_ms','p95_ms'}; dk = @(R,s) cellfun(@(m) v(R,s,m,1e3,2),dm,'Uni',0);
R = R3.dur_600; H('R3 XII','Delay at 600 s on the 1 ms scheduling grid, all messages (ms)'); hdr({'Scheme','Mean','Median','p95','Success','Success minus 0.1 s grid (pp)'});
for s = [six {'HARQ RTT'}], b = strrep(s{1},' RTT',''); row(s{1},[dk(R,s{1}) {v(R,s{1},'succ'),gr(R,s{1},R1.dur_600,b)}]); end
H('R3 reg','Registration delay at 600 s, pooled over runs (ms)'); hdr({'Scheme','Old mean','Old std','Mean','Std','Median','p95','p99','Spread slots: mean','Spread slots: median','Spread slots: p95'});
for s = [six {'HARQ RTT'}]
    o_ = po(R1.dur_600,strrep(s{1},' RTT',''),1); n_ = po(R3.dur_600,s{1},2); w_ = po(R3.spread_600,s{1},2);
    row(s{1}, arrayfun(@(x) sprintf('%.2f',1e3*x),[mean(o_) std(o_) mean(n_) std(n_) median(n_) prctile(n_,[95 99]) mean(w_) median(w_) prctile(w_,95)],'Uni',0));
end
R = R3.spread_600; H('R3 spread','Delay at 600 s with 8 fixed, evenly spread control slots, all messages (ms)'); hdr({'Scheme','Mean','Median','p95','Success'});
for s = [six {'HARQ RTT'}], row(s{1},[dk(R,s{1}) {v(R,s{1},'succ')}]); end
for m_ = {'delay_ms','mean';'med_ms','median';'p95_ms','95th percentile'}'
    H(['R3 VI/VII ' m_{2}],['Delay vs duration, ' m_{2} ' (ms)']); hdr([{'Duration (s)'} S]);
    for d = DU, R = R3.(['dur_' d{1}]); row(num2str(R.cfg.dur), cellfun(@(s) v(R,s,m_{1},1e3,2),S,'Uni',0)); end
end
R = R3.perscale; H('R3 XI','Delay vs PER scale (ms)'); hdr({'Scheme and scale','Mean','Median','p95'});
for s = {'FRS2','FRS3','Threshold','DAARS'}, for x = {'x0.5','x1.0','x1.5'}, n_ = [s{1} ' ' x{1}]; row(n_, dk(R,n_)); end, end
for T = {'600','VIII';'30','IX'}'
    R = R3.(['trem_' T{1}]); H(['R3 ' T{2}],['DAARS delay vs Trem error at ' T{1} ' s (ms)']); hdr({'+-L (s)','Mean','Median','p95'});
    for l = [0 1 5 10 30], row(num2str(l), dk(R,sprintf('DAARS L=%d',l))); end
end
R = R3.ablation; H('R3 Fig. 11','Ablation delay at 600 s (ms)'); hdr({'Variant','Mean','Median','p95'});
for s = {'FRS1','FRS2','Doppler-only','Priority-only (no Doppler)','Doppler+Priority','Full DAARS'}, row(s{1}, dk(R,s{1})); end
H('R3 Fig. 7','Delay vs load, mean / p95 (ms)'); hdr({'Paging /UE/min','FRS2 mean','FRS2 p95','DAARS mean','DAARS p95','FRS3 mean','FRS3 p95','FRS4 mean','FRS4 p95'});
for k = 1:8, R = R3.(sprintf('load_%d',k)); c = {}; for s = {'FRS2','DAARS','FRS3','FRS4'}, c = [c {v(R,s{1},'delay_ms',1e3,1),v(R,s{1},'p95_ms',1e3,1)}]; end, row(sprintf('%.2f',60*R.cfg.lam_p), c); end %#ok<AGROW>
for a = AR(2:3), R = R3.(sprintf('hold_%dkm',a)); B = R6.(sprintf('hold_%dkm',a)); H(sprintf('R3 hold %d km',a),sprintf('Hold rule delay, %d km area (s)',a)); hdr({'Scheme','Mean','Median','p95','Success minus 0.1 s grid (pp)'});
    for c = cs, for h = hs, n_ = [c{1} h{1}]; row(n_, {v(R,n_,'delay_ms',1,4),v(R,n_,'med_ms',1,4),v(R,n_,'p95_ms',1,3),gr(R,n_,B,n_)}); end, end
end
H('R3 grid','Effect of the 1 ms grid on the main comparisons (pp)'); hdr({'Duration (s)','FRS2, 1 ms - 0.1 s','DAARS, 1 ms - 0.1 s','DAARS - FRS2 on 1 ms','DAARS - FRS3 on 1 ms','DAARS - Threshold on 1 ms'});
for d = DU, R = R3.(['dur_' d{1}]); B = R1.(['dur_' d{1}]); row(num2str(R.cfg.dur), {gr(R,'FRS2',B,'FRS2'),gr(R,'DAARS',B,'DAARS'),p2(R,'DAARS','FRS2'),p2(R,'DAARS','FRS3'),p2(R,'DAARS','Threshold')}); end
fclose(fid); f_ = fullfile(dirn,'tables.md'); x_ = strrep(fileread(f_),'+-',char(177));
fid = fopen(f_,'w','n','UTF-8'); fwrite(fid,x_,'char'); fclose(fid);
T = cell2table(L,'VariableNames',{'table','row','column','value','ci95_halfwidth','N','seed_base','script','date','unit'});
writetable(T, fullfile(dirn,'numerical_ledger.csv')); fprintf('ledger rows: %d\n', size(L,1));

    function H(id,t), curT = id; fprintf(fid,'\n## %s: %s\n',id,t); end
    function hdr(c), curH = c; fprintf(fid,'\n| %s |\n|%s\n',strjoin(c,' | '),repmat('---|',1,numel(c))); end
    function raw(r,c), fprintf(fid,'| %s | %s |\n',r,strjoin(c,' | ')); end
    function row(r,c)
        raw(r,c);                                  % also parse "mean +- ci" cells into the ledger
        for q_ = 1:numel(c)
            x_ = sscanf(strrep(c{q_},'+-',' '),'%f'); if isempty(x_), continue; end
            if numel(x_) < 2, x_(2) = NaN; end
            led(r, curH{q_+1}, x_(1), x_(2));
        end
    end
    function led(r,c,val,ci)
        u_ = ''; if contains(c,'pp'), u_ = 'pp'; elseif contains(c,'%'), u_ = '%'; end
        L(end+1,:) = {curT, r, c, val, ci, R1.dur_600.N, R1.dur_600.base, 'rr_driver.m/rr_tables.m', R1.dur_600.date, u_};
    end
    function x = mu(R,s,m), x = nanmean(R.V(:,ix(R,s),strcmp(mn,m))); end
    function t = v(R,s,m,sc,dg)
        if nargin < 4, sc = 1; end, if nargin < 5, dg = 4; end
        xv_ = sc*R.V(:,ix(R,s),strcmp(mn,m)); t = sprintf('%.*f +- %.*f',dg,nanmean(xv_),dg,hw(xv_));
    end
    function t = gr(R,a_,B,b_), t = pd(rr_paired(R,a_,B,b_,'succ')); end
    function xp_ = po(R,s,c_), xp_ = []; i_ = ix(R,s); for r_ = 1:R.N, xp_ = [xp_; R.aux(r_).pool{i_}(:,c_)]; end, end %#ok<AGROW>
    function t = cv(x), t = sprintf('%.4f +- %.4f',nanmean(x),hw(x)); end
    function t = p2(R,a_,b_), t = pd(rr_paired(R,a_,R,b_,'succ')); end
    function t = pd(s), t = sprintf('%+.2f +- %.2f',100*s.diff,100*s.ci); end
    function t = gp(x), if all(isnan(x)), t = '-'; else, t = sprintf('%+.2f +- %.2f',100*nanmean(x),100*hw(x)); end, end
    function tie(n,R,s), a_ = rr_paired(R,s,R,[s ' orig-order'],'succ'); b_ = rr_paired(R,s,R,[s ' orig-order'],'delay_old'); row(n,{pd(a_),sprintf('%+.3f +- %.3f',1e3*b_.diff,1e3*b_.ci)}); end
    function sens(id,t,R,lv), H(id,t); hdr({t,'FRS2','FRS3','DAARS','DAARS - FRS2 (pp)','DAARS - FRS3 (pp)','DAARS slots/gen'});
        for l_ = lv, h_ = @(s) [s ' ' l_{1}]; row(l_{1},{v(R,h_('FRS2'),'succ'),v(R,h_('FRS3'),'succ'),v(R,h_('DAARS'),'succ'),p2(R,h_('DAARS'),h_('FRS2')),p2(R,h_('DAARS'),h_('FRS3')),v(R,h_('DAARS'),'slots_per_gen',1,3)}); end
    end
end
function i = ix(R,s), i = find(strcmp(R.names,s)); if numel(i) ~= 1, error('rr_tables:name','%s',s); end, end
function h = hw(x), x = x(~isnan(x)); h = 1.96*std(x)/sqrt(numel(x)); end
