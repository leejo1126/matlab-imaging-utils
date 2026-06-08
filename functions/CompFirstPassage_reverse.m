function [passageTime_median,passageTime_CI,passageTimes] =  CompFirstPassage_reverse(traj_list,varargin)
% 
%% Outputs
% passageTime_median,
% passageTime_CI - confidence interval (95%) 
% passageTimes - cell array, full distribution of passage times

defaults = cell(0,3); % 
% shared parameters for moving average
defaults(end+1,:) = {'d_contact','positive',0}; % separation distance considered contact. also used for window size at d_start
defaults(end+1,:) = {'d_start','positive',1}; % multiplier of the median distance. used for start separation;  
pars = ParseVariableArguments(varargin,defaults,mfilename);
% pars = ParseVariableArguments([],defaults,mfilename);

if pars.d_contact == 0
    allTraj = cat(1,traj_list{:});
    pars.d_contact = quantile(allTraj(:),.01);
end
d_int = pars.d_contact;  % nm  (window size)
d_low = pars.d_contact;  % nm

T = size(traj_list{1},2); % total time points 
nExp = length(traj_list);
passageTime_median = nan(nExp,1);
passageTime_CI = nan(nExp,2);
pt_gm = nan(nExp,1);            % mean  (not currently returned)
pt_gse = nan(nExp,1);           % standard error (not currently returned)
passageTimes = cell(nExp,1);
% figure(6); clf;
for m=1:nExp
    traj = traj_list{m};
    d_high = pars.d_start*nanmedian(traj(:)); % 400; % nm
    nT = size(traj,1);
    passageTimes{m} = cell(nT,1);
    for t=1:nT  % t=2
        isA = traj(t,:) > 0 & traj(t,:) < d_low;
        isB = traj(t,:) > d_high & traj(t,:) < d_high + d_int; %isA and isB is switched to get the reverse passage time from close to far
        % figure(3); clf; imagesc([isA; isB]);
        as = find(isA);
        bs = find(isB);
        tt = 0; 
        k=0;
        gaps = zeros(length(as),1);
        while tt<T && ~isempty(as)  && ~isempty(bs)
            tt = as(1); %
            bs(bs<tt) = [];
            if ~isempty(bs)
                bt = bs(1);
                at = max(as(as<bs(1)));
                k=k+1;
                gaps(k) = bt-at;
                as(as<bt) = [];
            end
        end
        gaps(gaps==0) = [];
        if ~isempty(gaps)
            passageTimes{m}{t} = gaps;
        end
    end
    try
    pt = cat(1,passageTimes{m}{:});
    passageTime_median(m) = nanmedian(pt);
    [passageTime_median(m), passageTime_CI(m,:)] = MedianWithCI(pt,'cI',95);
    pt_gm(m) = nanmean(pt);
    pt_gse(m) = nanstd(pt)/sqrt(-1+sum(~isnan(pt)));
    passageTimes{m} = pt;
    % figure(6); subplot(1,7,m); hist(pt,0:30:dMax); xlim([0,dMax]);
    % ylabel(nanmedian(pt));
    % title(dis_g(m))
    % pause(.1);
    catch
    end
end