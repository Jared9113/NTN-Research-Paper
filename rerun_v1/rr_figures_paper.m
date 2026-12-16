function rr_figures_paper(dirn, out)
% Figures at final print size for a two-column IEEE paper (8.8 cm or 18 cm wide,
% 8 pt text). Drawn only from <dirn>/results.mat. EPS for LaTeX, PNG for checking.
A = load(fullfile(dirn,'results.mat')); if ~exist(out,'dir'), mkdir(out); end
mn = A.meta.metrics; assert(strcmp(A.R1.dur_600.cfg.grid,'1ms') && strcmp(A.R4.pos_400km.cfg.grid,'1ms'));
key = {'FRS2','FRS3','Zone','Threshold','DAARS'};
lab = {'FRS, N_{rep} = 2','FRS, N_{rep} = 3','Zone-based','Threshold-based','DAARS'};
col = [37 125 224; 244 114 48; 0 184 148; 242 166 0; 106 76 226]/255; mk = {'o','s','^','d','p'}; ls = {'-','--',':','-.','-'};
DU = {'30','60','120','180','300','600','862p1'}; D = cellfun(@(d) A.R1.(['dur_' d]).cfg.dur, DU);

f = nf(8.8,8.2); axes('Position',[.15 .37 .82 .6]); hold on;                        % Fig. 5
for k = 1:5, [y,e] = cellfun(@(d) st(A.R1.(['dur_' d]),key{k},'succ'), DU); eb(D,y,e,k); end
set(gca,'XScale','log','XTick',D,'XTickLabel',{'30','60','120','180','300','600','862'},'XMinorTick','off'); xlim([27 960]);
xlabel('Pass duration (s)'); ylabel('Success probability'); lg(lab,[.12 .01 .8 .2],2); fin(f,'fig05_duration');

f = nf(8.8,6.4); axes('Position',[.15 .17 .81 .79]); hold on; R = A.R3.dur_600; h = [];   % Fig. 6
for k = [1 2 5]
    x = []; i = strcmp(R.names,key{k}); for r = 1:R.N, x = [x; R.aux(r).pool{i}(:,2)]; end %#ok<AGROW>
    x = sort(1e3*x); j = unique(round(linspace(1,numel(x),1500)));
    h(end+1) = plot([0; x(1); x(j)],[0; 0; j'/numel(x)],ls{k},'Color',col(k,:),'LineWidth',1.4); %#ok<AGROW>
end
xlim([0 8]); ylim([0 1]); xlabel('Registration delay (ms)'); ylabel('Cumulative probability'); legend(h,lab([1 2 5]),'Location','southeast','Box','off'); fin(f,'fig06_delay_cdf');

f = nf(8.8,10.5); Lr = arrayfun(@(k) 60*A.R1.(sprintf('load_%d',k)).cfg.lam_p,1:8); m = {'util','delay_ms'}; sc = [100 1e3]; yl = {'Slot utilisation (%)','Mean delay (ms)'}; % Fig. 7
for p = 1:2
    axes('Position',[.15 .60-.49*(p-1) .81 .37]); hold on;
    for k = [1 5], [y,e] = arrayfun(@(i) st(A.R1.(sprintf('load_%d',i)),key{k},m{p}),1:8); eb(Lr,sc(p)*y,sc(p)*e,k); end
    ylabel(yl{p}); xlim([0 31]); if p == 1, legend(lab([1 5]),'Location','northwest','Box','off'); else, set(gca,'YScale','log','YTick',[3 10 30 100],'YMinorTick','off'); ylim([2 200]); xlabel('Paging arrivals per UE per minute'); end
end
fin(f,'fig07_load');

f = nf(8.8,6.2); axes('Position',[.16 .12 .81 .84]); hold on; R = A.R1.dur_600; E = cat(3,R.aux.edge); kk = [1 5];   % Fig. 9
for s = 1:2
    e = squeeze(E(strcmp(R.names,key{kk(s)}),:,:))'; x = {e(:,1)./e(:,2), e(:,3)./e(:,4)};
    y = cellfun(@nanmean,x); hh = cellfun(@(z) 1.96*nanstd(z)/sqrt(sum(~isnan(z))),x);
    errorbar((1:2)+0.1*(2*s-3),y,hh,mk{kk(s)},'Color',col(kk(s),:),'MarkerFaceColor',col(kk(s),:),'LineWidth',1.2,'MarkerSize',5);
end
set(gca,'XTick',1:2,'XTickLabel',{'Centre (< 15 km)','Edge (35-50 km)'}); xlim([.5 2.5]); ylabel('Success probability'); legend(lab(kk),'Location','northeast','Box','off'); fin(f,'fig09_centre_edge');

f = nf(8.8,6.6); axes('Position',[.15 .17 .81 .79]); hold on; n = {'FRS2','FRS3','FRS4','FRS5'};              % Fig. 10
x = cellfun(@(s) st(R,s,'slots_per_gen'),n); [y,e] = cellfun(@(s) st(R,s,'succ'),n); eb(x,y,e,1);
for k = [4 5], [y1,e1] = st(R,key{k},'succ'); errorbar(st(R,key{k},'slots_per_gen'),y1,e1,mk{k},'Color',col(k,:),'MarkerFaceColor',col(k,:),'LineWidth',1.2,'MarkerSize',6); end
for i = 1:4, text(x(i)+.07,y(i)-.004,sprintf('N_{rep} = %d',i+1),'Color',[.3 .3 .3],'FontSize',8); end
xlim([1.8 5.7]); xlabel('Slots per generated message'); ylabel('Success probability'); legend({'FRS, N_{rep} = 2 to 5','Threshold-based','DAARS'},'Location','southeast','Box','off'); fin(f,'fig10_tradeoff');

dots(A.R1.ablation,{'FRS2','Doppler-only','Priority-only (no Doppler)','Doppler+Priority','Full DAARS'},{'FRS, N_{rep} = 2','Doppler only','Priority only','Doppler + priority','Full DAARS'},'fig11_ablation');
dots(A.R1.dur_600,{'Zone','FRS2','DAARS','Threshold','FRS3','FRS4','FRS5','HARQ'},{'Zone-based','FRS, N_{rep} = 2','DAARS','Threshold-based','FRS, N_{rep} = 3','FRS, N_{rep} = 4','FRS, N_{rep} = 5','HARQ (idealised)'},'fig12_all_schemes');

f = nf(18,6.6); hh = [0 10 30 90]; ck = [1 2 4 5]; ar = [100 400 800];                                         % new: hold
for a = 1:2
    axes('Position',[.075+.48*(a-1) .28 .42 .63]); hold on; R = A.R6.(sprintf('hold_%dkm',ar(a+1)));
    for k = ck, nm = [key(k) arrayfun(@(q) sprintf('%s hold=%d s=0',key{k},q),hh(2:4),'Uni',0)]; [y,e] = cellfun(@(s) st(R,s,'succ'),nm); eb(hh,y,e,k); end
    xlim([-4 95]); set(gca,'XTick',hh); xlabel('Hold limit T_{hold} (s)'); title(sprintf('%d x %d km area',ar(a+1),ar(a+1)),'FontWeight','normal'); if a == 1, ylabel('Success probability'); end
end
lg(lab(ck),[.2 .01 .62 .08],4); fin(f,'fig13_hold_gain');

f = nf(18,6.6); sg = [0 1 10 50]; g = {'FRS2-precomp','FRS3-precomp','','Threshold','DAARS'};                   % new: pre-compensation
for a = 1:3
    axes('Position',[.07+.318*(a-1) .28 .27 .63]); hold on; R = A.R4.(sprintf('pos_%dkm',ar(a)));
    for k = ck, [y,e] = arrayfun(@(s) st(R,sprintf('%s s=%dkm run',g{k},s),'succ'),sg); eb(1:4,y,e,k); end
    set(gca,'XTick',1:4,'XTickLabel',{'0','1','10','50'}); xlim([.7 4.3]); ylim([.35 .95]); title(sprintf('%d x %d km area',ar(a),ar(a)),'FontWeight','normal'); xlabel('Position error \sigma (km)'); if a == 1, ylabel('Success probability'); end
end
lg({'FRS, N_{rep} = 2, pre-compensated','FRS, N_{rep} = 3, pre-compensated','Threshold-based','DAARS'},[.05 .01 .92 .08],4); fin(f,'fig14_precompensation');

    function eb(x_,y_,e_,k_), errorbar(x_,y_,e_,[ls{k_} mk{k_}],'Color',col(k_,:),'LineWidth',1.2,'MarkerFaceColor',col(k_,:),'MarkerSize',4,'CapSize',3); end
    function lg(l_,p_,c_), q_ = legend(l_,'Box','off','NumColumns',c_,'FontSize',8); set(q_,'Units','normalized','Position',p_); end
    function dots(R_,n_,l_,fn_)
        f_ = nf(8.8,.62*numel(n_)+1.9); axes('Position',[.30 1.15/(.62*numel(n_)+1.9) .66 1-1.35/(.62*numel(n_)+1.9)]); hold on; [y_,e_] = cellfun(@(s) st(R_,s,'succ'),n_); N_ = numel(n_); r_ = max(y_)-min(y_);
        for i_ = 1:N_, plot(y_(i_)+[-1 1]*e_(i_),[i_ i_],'-','Color',col(1,:),'LineWidth',1.6); plot(y_(i_),i_,'o','Color',col(1,:),'MarkerFaceColor',col(1,:),'MarkerSize',5); text(y_(i_)+e_(i_)+.03*r_,i_,sprintf('%.4f',y_(i_)),'FontSize',8); end
        set(gca,'YTick',1:N_,'YTickLabel',l_,'YDir','reverse'); ylim([.4 N_+.6]); xlim([min(y_)-.08*r_ max(y_)+.27*r_]); xlabel('Success probability'); fin(f_,fn_);
    end
    function [m_,e_] = st(R_,s_,q_), v_ = R_.V(:,strcmp(R_.names,s_),strcmp(mn,q_)); m_ = nanmean(v_); e_ = 1.96*nanstd(v_)/sqrt(sum(~isnan(v_))); end
    function f_ = nf(w_,h_), f_ = figure('Visible','off','Color','w','Units','centimeters','Position',[2 2 w_ h_],'PaperPositionMode','auto','Renderer','painters'); end
    function fin(f_,n_)
        set(findall(f_,'Type','axes'),'FontSize',8,'FontName','Times New Roman','Box','off','YGrid','on','GridColor',[.7 .7 .7],'GridAlpha',.35,'TickDir','out','TitleFontSizeMultiplier',1,'LabelFontSizeMultiplier',1);
        set(findall(f_,'Type','text'),'FontName','Times New Roman'); set(findall(f_,'Type','legend'),'FontName','Times New Roman','FontSize',8);
        print(f_,fullfile(out,n_),'-dpng','-r300'); print(f_,fullfile(out,n_),'-depsc2'); close(f_);
    end
end
