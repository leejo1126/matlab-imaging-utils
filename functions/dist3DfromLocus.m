function min_distance = dist3DfromLocus(point_nm, regions, stageZ, varargin)
% Calculate minimum distance from a point to any region in nanometers using actual stage Z positions.
%
% Inputs:
%   point_nm           - [x, y, z] coordinates of the spot in nanometers.
%   regions            - Cell array of region structures from findDensities.
%   'pixel_size_xy_nm' - Pixel size in x,y dimensions (nanometers).
%   'stageZ'           - A vector containing the actual Z-position (in nm) for each Z-slice.
%                      Its length must equal imageSize(3).
%
% Output:
%   min_distance - Minimum distance to any region in nanometers.
%                  Returns 0 if the point is inside any region.
%                  Returns NaN if the point is outside image bounds.

% --- Define and Parse Input Arguments ---
defaults = cell(0,3);
defaults(end+1,:) = {'imageSize','integer', [2034, 2034, 5]};
defaults(end+1,:) = {'pixel_size_xy_nm','integer', 108};
pars = ParseVariableArguments(varargin,defaults,mfilename);

% --- Initial Checks ---
if isempty(regions)
    min_distance = NaN;
    return;
end

if length(stageZ) ~= pars.imageSize(3)
    error('The length of "stageZ" (%d) must match the Z-dimension of "imageSize" (%d).', ...
          length(stageZ), pars.imageSize(3));
end
% Ensure stageZ is a column vector for consistent indexing later
stageZ = stageZ(:); 

% --- Convert point from nm to pixel coordinates ---
% Input is [x, y, z] but MATLAB indexing is [y, x, z]

% X and Y conversion remains the same
y_pixel = point_nm(2) / pars.pixel_size_xy_nm;
x_pixel = point_nm(1) / pars.pixel_size_xy_nm;

%% MODIFIED: Find the closest Z-slice index for the given Z-position in nm
% Instead of dividing by a fixed size, we find the index in stageZ
% that is nearest to our point's z-coordinate.
[~, z_pixel] = min(abs(stageZ - point_nm(3)));

% Combine into a single point in pixel coordinates
point_pixels = [y_pixel, x_pixel, z_pixel];

% Round to nearest integer pixel for bounds and inside/outside checks
point_pixels_rounded = round(point_pixels);
% The z-pixel is already an integer index from the 'min' operation, no rounding needed.
point_pixels_rounded(3) = z_pixel; 

% --- Check if point is within image bounds ---
if point_pixels_rounded(1) < 1 || point_pixels_rounded(1) > pars.imageSize(1) || ...
   point_pixels_rounded(2) < 1 || point_pixels_rounded(2) > pars.imageSize(2) || ...
   point_pixels_rounded(3) < 1 || point_pixels_rounded(3) > pars.imageSize(3)
    min_distance = NaN;
    return;
end

% --- Check if point is inside any region ---
pointLinearIdx = sub2ind(pars.imageSize, point_pixels_rounded(1), ...
                        point_pixels_rounded(2), point_pixels_rounded(3));

for i = 1:length(regions)
    if any(regions{i}.PixelIdxList == pointLinearIdx)
        min_distance = 0;
        return;
    end
end

% --- Point is not inside any region, find minimum distance ---
min_distance = Inf;

for i = 1:length(regions)
    % Get pixel indices (y,x,z) for all pixels in the current region
    [y_coords, x_coords, z_coords] = ind2sub(pars.imageSize, regions{i}.PixelIdxList);
    
    % Convert pixel coordinates to nanometers
    x_coords_nm = x_coords * pars.pixel_size_xy_nm;
    y_coords_nm = y_coords * pars.pixel_size_xy_nm;
    
    %% MODIFIED: Convert Z-indices to nm using the stageZ lookup table
    % Instead of multiplying by a fixed pixel size, we use the z_coords
    % as indices to get the actual Z positions from our stageZ vector.
    z_coords_nm = stageZ(z_coords);
    
    % Calculate Euclidean distance from the input point to every pixel in the region
    % Input point is [x, y, z] format
    region_distances = sqrt((x_coords_nm - point_nm(1)).^2 + ...
                           (y_coords_nm - point_nm(2)).^2 + ...
                           (z_coords_nm - point_nm(3)).^2);
    
    % Find the minimum distance to this specific region
    region_min_dist = min(region_distances);
    
    % Update the overall minimum distance found so far
    if region_min_dist < min_distance
        min_distance = region_min_dist;
    end
end

end