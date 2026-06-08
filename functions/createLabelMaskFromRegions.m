function labelMask = createLabelMaskFromRegions(regions, originalSize)
    % createLabelMaskFromRegions - Converts region data into a 3D label mask.
    %
    % Inputs:
    %   regions      - Cell array of region structures from findDensities.
    %   originalSize - The size of the original 3D image (e.g., from size(image3D)).
    %
    % Output:
    %   labelMask    - A 3D matrix of size originalSize where each region is
    %                  assigned a unique integer label.
    
    % Initialize an output matrix of zeros.
    % Use 'uint16' to allow for more than 255 regions, which is a common
    % limitation of 'uint8'. uint16 can handle up to 65,535 regions.
    labelMask = zeros(originalSize, 'uint16');
    
    % Check if any regions were found
    if isempty(regions)
        warning('Region list is empty. Returning an empty mask.');
        return;
    end
    
    % Loop through each found region
    for k = 1:length(regions)
        % Get the current region's data
        currentRegion = regions{k};
        
        % The magic step: Use the linear pixel indices from the region
        % to assign a unique label (k) to all pixels in that region in
        % the output mask.
        if ~isempty(currentRegion.PixelIdxList)
            labelMask(currentRegion.PixelIdxList) = k;
        end
    end
end