% Filename: loadIFDataset.m

function compiledData = loadIFDataset(fileList, conditions, numFOVperCnd, varargin)
% processDataset - Reads, compiles, and structures data from a list of CSV files.
%
%   INPUTS:
%       fileList     - Cell array of full file paths for one dataset (e.g., all brd4 files).
%       conditions   - Cell array of condition names (e.g., {'ctrl', 'IAA'}).
%       numFOVperCnd - Scalar, the number of fields of view per condition.
%
%   OUTPUT:
%       compiledData - A struct where each field is a condition, containing
%                      the compiled Area, TotalIntensity, etc.
defaults = cell(0,3);
defaults(end+1,:) = {'loadPixelIdx', 'boolean', false}; % should implement PixelIdxList loading sometime
pars = ParseVariableArguments(varargin, defaults, mfilename);
    fprintf('--- Starting new dataset processing ---\n');
    
    compiledData = struct(); % Initialize the output struct for this dataset

    % Loop over each condition
    for c = 1:numel(conditions)
        currentCondition = conditions{c};
        fprintf('  Processing condition: %s...\n', currentCondition);

        % Pre-allocation for efficiency
        cellIdxDataCell = cell(numFOVperCnd, 1);
        densityIdxDataCell = cell(numFOVperCnd, 1);
        comDataCell =  cell(numFOVperCnd, 1);
        volumeDataCell = cell(numFOVperCnd, 1);
        areaDataCell = cell(numFOVperCnd, 1);
        intensityDataCell = cell(numFOVperCnd, 1);

        cellIdxOffset = 0; % Reset the global cell index for each new condition
        densityIdxOffset = 0; % Reset the global density index for each new condition

        % Loop over each Field of View (FOV) for the current condition
        for fov = 1:numFOVperCnd
            fileIndex = (c - 1) * numFOVperCnd + fov;
            
            % Check if file index is out of bounds (can happen if files are missing)
            if fileIndex > numel(fileList)
                fprintf('  Warning: Missing file for condition %s, FOV %d. Skipping.\n', currentCondition, fov);
                continue;
            end
            
            fovData = readmatrix(fileList{fileIndex});
            
            if isempty(fovData)
                fprintf('  Warning: File %s is empty. Skipping.\n', fileList{fileIndex});
                continue;
            end

            % Collect data into cell arrays
            localCellIdx = fovData(:, 1);
            cellIdxDataCell{fov} = localCellIdx + cellIdxOffset;
            localDensityIdx = fovData(:, 2);
            densityIdxDataCell{fov} = localDensityIdx + densityIdxOffset;  
            comDataCell{fov} = fovData(:,3:5);
            volumeDataCell{fov} = fovData(:, 6);
            areaDataCell{fov} = fovData(:, 7);
            intensityDataCell{fov} = fovData(:, 8);

            
            if ~isempty(localCellIdx)
                cellIdxOffset = cellIdxOffset + max(localCellIdx);
                densityIdxOffset = densityIdxOffset + max(localDensityIdx);
            end
        end
        
        % Consolidate data for the condition
        final_CellIdx = vertcat(cellIdxDataCell{:});
        final_DensityIdx = vertcat(densityIdxDataCell{:});
        final_Com = vertcat(comDataCell{:});
        final_Volume = vertcat(volumeDataCell{:});
        final_Area = vertcat(areaDataCell{:});
        final_TotalIntensity = vertcat(intensityDataCell{:});

        
        % Efficiently calculate the 'Number' per cell
        if ~isempty(final_CellIdx)
            valid_indices = final_CellIdx(final_CellIdx > 0); 
            final_Number = accumarray(valid_indices, 1, [], @sum, 0); % Added fill value
        else
            final_Number = [];
        end

        % Store all compiled data in a field named after the current condition
        compiledData.(currentCondition).CellIdx = final_CellIdx;
        compiledData.(currentCondition).DensityIdx = final_DensityIdx;
        compiledData.(currentCondition).CenterOfMass = final_Com;
        compiledData.(currentCondition).Volume = final_Volume;
        compiledData.(currentCondition).Area = final_Area;
        compiledData.(currentCondition).TotalIntensity = final_TotalIntensity;
        compiledData.(currentCondition).Number = final_Number;
    end
    fprintf('--- Dataset processing complete ---\n\n');
end