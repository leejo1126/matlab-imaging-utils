function [assigned_label, distance_nm] = assignSpotToCell(mask_frame, x_nm, y_nm, varargin)
%assignSpotToCell Finds which cell a spot belongs to, with a search tolerance.
%
%   [assigned_label, distance_nm] = assignSpotToCell(mask_frame, x_nm, y_nm, ...
%                                   pixel_size_xy_nm, max_search_dist_nm)
%
%   This function determines the label of the cell that a given spot falls
%   on. If the spot falls on the background (label 0), it searches for the
%   nearest cell within a specified maximum distance.
%
%   INPUTS:
%   mask_frame         - 2D matrix of the segmented cell masks for a single frame.
%                        Each cell should have a unique integer label > 0.
%                        Background should be 0.
%   x_nm, y_nm         - The X and Y coordinates of the spot in nanometers.
%
%   OUTPUTS:
%   assigned_label     - The integer label of the assigned cell. Returns 0 if
%                        the spot is out of bounds or no cell is found
%                        within the search distance.
%   distance_nm        - The distance in nanometers from the spot to the
%                        assigned cell. This is 0 if the spot is directly
%                        on a cell, the calculated distance if found via
%                        searching, or Inf if no cell is assigned.
% optional parameters
%   pixel_size_xy_nm   - The size of a pixel in nanometers.
%   max_search_dist_nm - The maximum distance (in nm) to search for a cell if
%                        the spot is on the background.
defaults = cell(0,3);
% data loading
defaults(end+1,:) = {'verbose','boolean',false}; 
defaults(end+1,:) = {'pixel_size_xy_nm','integer','108'}; % 
defaults(end+1,:) = {'max_search_dist_nm','integer','500'}; % 
pars = ParseVariableArguments(varargin,defaults,mfilename);

    % Convert spot coordinates from nanometers to pixels
    y_px = round(y_nm / pars.pixel_size_xy_nm);
    x_px = round(x_nm / pars.pixel_size_xy_nm);

    % --- Step 1: Check if coordinates are within the mask boundaries ---
    [height, width] = size(mask_frame);
    if y_px < 1 || y_px > height || x_px < 1 || x_px > width
        % Spot is outside the image frame
        assigned_label = 0;
        distance_nm = Inf;
        return;
    end

    % --- Step 2: Perform the initial check at the spot's location ---
    initial_label = mask_frame(y_px, x_px);

    if initial_label > 0
        % The spot is directly on a cell.
        assigned_label = initial_label;
        distance_nm = 0;
    else
        % The spot is on the background (label 0). Search for a nearby cell.
        
        % Create a binary mask of all cells
        all_cells_binary_mask = mask_frame > 0;
        
        % Calculate the distance transform to find the nearest cell for every pixel
        [D, IDX] = bwdist(all_cells_binary_mask);
        
        % Find the distance from our spot to the nearest cell
        dist_to_closest_cell_px = D(y_px, x_px);
        dist_to_closest_cell_nm = dist_to_closest_cell_px * pars.pixel_size_xy_nm;
        
        % --- Step 3: Check if the closest cell is within our tolerance ---
        if dist_to_closest_cell_nm <= pars.max_search_dist_nm
            % It is! Find the label of that closest cell.
            closest_cell_pixel_idx = IDX(y_px, x_px);
            assigned_label = mask_frame(closest_cell_pixel_idx);
            distance_nm = dist_to_closest_cell_nm;
        else
            % The closest cell is too far away.
            assigned_label = 0;
            distance_nm = Inf; % Use Inf to indicate it's beyond the max distance
        end
    end
end