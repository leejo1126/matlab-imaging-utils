function traceIdStartEnd = FindProcessiveFrames(dis1D, varargin)
% dis1D: 3600x1 vector (single trace)
% Returns: traceIdStartEnd [StartFrame, EndFrame]

% Ensure input is a column vector
dis1D = dis1D(:);
T = length(dis1D);

% --- Argument Parsing ---
defaults = cell(0,3); 
defaults(end+1,:) = {'minD', 'positive', []}; 
defaults(end+1,:) = {'maxD', 'positive', inf}; 
defaults(end+1,:) = {'minProx', 'positive', inf}; 
defaults(end+1,:) = {'maxLen', 'positive', 60}; 
defaults(end+1,:) = {'minLen', 'positive', 20}; 
defaults(end+1,:) = {'maxMiss', 'positive', 0.1}; 
defaults(end+1,:) = {'maxSingle', 'positive', 0.24}; 
defaults(end+1,:) = {'maxBackStep', 'positive', 0.2}; 
defaults(end+1,:) = {'maxBackDist', 'positive', 0.5}; 
pars = ParseVariableArguments(varargin, defaults, mfilename);

if isempty(pars.minD)
    pars.minD = 2 * nanmedian(dis1D);
end

% --- Pre-processing ---
[pa, ismiss] = fillmissing(dis1D, "linear", 1, "EndValues", "none");
a = diff(pa);    
an = a; an(a > 0) = nan; % Closing/Forward steps
ap = a; ap(a < 0) = nan; % Back steps

traceIdStartEnd = zeros(100, 2); 
k = 0;
tLastEnd = 0;

% --- Sliding Window Search ---
for t = 1 : T - pars.maxLen
    tt = t : t + pars.maxLen - 1;
    [d1, t1_rel] = max(pa(tt));
    [d0, t0_rel] = min(pa(tt));
    
    passageSize = d1 - d0;
    
    % Direction check: Max distance must occur before Min distance
    if t0_rel > t1_rel && (t0_rel - t1_rel) >= pars.minLen && passageSize > pars.minD
        
        ts_idx = t + (t1_rel : t0_rel) - 1;
        nMiss = sum(ismiss(ts_idx));
        
        % Step analysis
        tr = dis1D(ts_idx);
        obsSteps = tr(~isnan(tr));
        stepSizes = abs(diff(obsSteps));
        
        % Movement Quality Metrics
        closingSteps = -nansum(an(ts_idx(1:end-1)));
        openingSteps = nansum(ap(ts_idx(1:end-1)));
        numClosingSteps = sum(~isnan(an(ts_idx(1:end-1))));
        numOpeningSteps = sum(~isnan(ap(ts_idx(1:end-1))));
        totSteps = numOpeningSteps + numClosingSteps;

        % --- Criteria Check ---
        isValid = (passageSize > pars.minD) && ...
                  (openingSteps < pars.maxBackDist * passageSize) && ...
                  (numOpeningSteps < pars.maxBackStep * totSteps) && ...
                  (nMiss / length(ts_idx) < pars.maxMiss) && ...
                  (isempty(stepSizes) || max(stepSizes) < pars.maxSingle * passageSize) && ...
                  (d0 < pars.minProx) && (d1 < pars.maxD);

        if isValid
            tStart = t + t1_rel - 1;
            tEnd   = t + t0_rel - 1;

            % Prevent redundant detections of the same event
            if tStart > tLastEnd
                k = k + 1;
                traceIdStartEnd(k, :) = [tStart, tEnd];
                tLastEnd = tEnd; 
            end
        end
    end
end

% --- Cleanup ---
traceIdStartEnd(traceIdStartEnd(:,1) == 0, :) = [];