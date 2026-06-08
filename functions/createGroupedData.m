function [groupedData, groupLabels] = createGroupedData(dataCell, labelCell)
%CREATEGROUPEDDATA Prepares data for plotting functions like violinplot or boxplot.
%   Takes multiple data vectors and combines them into a single vector with a
%   corresponding grouping variable.
%
%   SYNTAX:
%   [groupedData, groupLabels] = createGroupedData(dataCell, labelCell)
%
%   INPUTS:
%   dataCell  - A cell array where each cell contains a numeric vector of data.
%               e.g., {data_group1, data_group2, data_group3}
%   labelCell - A cell array of strings containing the name for each data group.
%               e.g., {'Group 1', 'Group 2', 'Group 3'}
%
%   OUTPUTS:
%   groupedData - A single column vector containing all data from dataCell concatenated.
%   groupLabels - A cell array of strings of the same length as groupedData,
%                 indicating the group for each data point.
%
%   EXAMPLE:
%   ctrl = randn(50, 1);
%   treat1 = randn(75, 1) + 1;
%   [plotData, plotLabels] = createGroupedData({ctrl, treat1}, {'Control', 'Treatment'});
%   violinplot(plotData, plotLabels);

% --- Input Validation ---
if numel(dataCell) ~= numel(labelCell)
    error('The number of data cells must match the number of labels.');
end

% --- Initialization ---
% Pre-allocating is more efficient, but for typical plot sizes, growing is fine.
% We'll initialize empty column arrays for robustness.
groupedData = zeros(0, 1);
groupLabels = cell(0, 1);

% --- Main Loop ---
for i = 1:numel(dataCell)
    % Get the data and label for the current group
    currentData = dataCell{i};
    currentLabel = labelCell{i};

    % Ensure data is a column vector to prevent concatenation errors
    currentData = currentData(:);

    % Create the corresponding labels for this chunk of data
    numPoints = numel(currentData);
    newLabels = repmat({currentLabel}, numPoints, 1);

    % Append the current data and labels to the main arrays
    groupedData = [groupedData; currentData];
    groupLabels = [groupLabels; newLabels];

end
groupLabels = categorical(groupLabels);
groupLabels = reordercats(groupLabels, labelCell);
end