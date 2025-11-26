clc;
clear;
% The derivation of the equations in this program is shouwn in a paper published in journal of Composite Structures. 
% Title of the paper：" A Novel Methodology for Determining the FRP-to-Steel/Concrete Bond-Slip Relationship from Load-Displacement Curves under Thermal Effects"
% This program uses test data from (Guo, 2023) https://doi.org/10.1016/j.conbuildmat.2022.129836

% Load the measured load-slip data from the Excel file
[num]=xlsread('C:\Users\guodo\Desktop\smooth\load slip.xlsx', 1);

% "C:\Users\guodo\Desktop\smooth\load slip.xlsx" is the storage location of the measured load-slip data;
% Please ensure that the test slip and load are placed in the first and second columns of "Sheet 1" in the file "load slip.xlsx";
% NOTE: The unit for load is "N", and the unit for slip is "m".

% Define parameters
samplingInterval = 1;  
% A larger sampling interval can be used to improve computational efficiency at the cost of reduced accuracy;
slipResolution = 0.0003e-3;
% "Resolution_Slip" is the interval between two data points considered in the calculation of the bond-slip curves;
smoothingParam = 0.999;
% Value of the selected smoothing parameter;

% Experimental settings
deltaT = 15; 
% Consideration of temperature variation: 
% 1.Yes, Delta_T = experimental temperature - mounting temperature;
% 2. No, Delta_T = 0;
considerSubstrateDeformation = 1;
% Consideration of substrate deformation;
% Set considerSubstrateDeformation to 1 if substrate deformation is considered;
% Set considerSubstrateDeformation to 0 if substrate deformation is not considered;

loadingScheme = 1;
% Do not change if substrate deformation is not considered;
% For consideration of loading schemes: 
% Set "loadingScheme=1" for pull-pull loading scheme; 
% Set "loadingScheme=2" for pull-push loading scheme;

% FRP plate parameters
elasticModulusFRP = 1.41E11; %Unit: Pa
widthFRP = 0.08; % Unit: m
thicknessFRP = 0.0015; % Unit: m
thermalExpansionFRP = 4.2E-6;

% Substrate parameters (if applicable)
elasticModulusSubstrate = 2.046E11; %Unit: Pa
widthSubstrate = 0.08;% Unit: m
thicknessSubstrate = 0.0075;% Unit: m
thermalExpansionSubstrate = 10.4E-6;

% Prepare data
xOriginal = num(:,1);
yOriginal = num(:,2);

% Sort the data by x value
sortedData = sortrows([xOriginal, yOriginal], 1);

% Sample data
totalPoints = size(sortedData, 1);
sampleIndices = 1:samplingInterval:totalPoints;
sampledData = sortedData(sampleIndices, :);
x = sampledData(:, 1);
y = sampledData(:, 2);

% Plot original data to check its quality
figure('Name', 'Original Load-slip Data');
plot(x, y);
xlabel('Slip at loaded end (m)');
ylabel('Load (N)');
title('Original Load-slip Data');
grid on;

% Prepare data for fitting
[xData, yData] = prepareCurveData(x, y);

% Set up fittype and options for smoothing spline
ft = fittype('smoothingspline');
opts = fitoptions('Method', 'SmoothingSpline');
opts.Normalize = 'on';
opts.SmoothingParam = smoothingParam;

% Fit model to data
[fitResult, gof] = fit(xData, yData, ft, opts);

% Generate smooth data
xSmooth = (min(x):slipResolution:max(x))';
ySmooth = feval(fitResult, xSmooth);

% Plot the smoothed data to verify
figure('Name', 'Smoothed Load-slip Data');
plot(x, y, 'b-', 'DisplayName', 'Original data');
hold on;
plot(xSmooth, ySmooth, 'r-', 'DisplayName', 'Smoothed data');
legend('Location', 'NorthEast');
xlabel('Slip at loaded end (m)');
ylabel('Load (N)');
title(sprintf('Smoothing parameter = %.3f', smoothingParam));
grid on;
hold off;

% Calculate stress based on loading schemes
if considerSubstrateDeformation
    alpha = (elasticModulusFRP * widthFRP * thicknessFRP) / (elasticModulusSubstrate * widthSubstrate * thicknessSubstrate);
else
    alpha = 0;
end

slip = (xSmooth(1:end-1) + xSmooth(2:end)) / 2;
stress = zeros(size(slip));
for i = 1:length(slip)
    if loadingScheme == 1 % Pull-pull loading scheme
        stress(i) = (1 / widthFRP) * ((1 / (elasticModulusFRP * widthFRP * thicknessFRP * (1 + alpha)) * (ySmooth(i) + ySmooth(i+1)) / 2 + ...
                     (thermalExpansionFRP - thermalExpansionSubstrate) * deltaT) * ...
                     (ySmooth(i+1) - ySmooth(i)) / (xSmooth(i+1) - xSmooth(i)));
    elseif loadingScheme == 2 % Pull-push loading scheme
        stress(i) = (1 / widthFRP) * ((1 / (elasticModulusFRP * widthFRP * thicknessFRP * (1 + alpha)) * (ySmooth(i) + ySmooth(i+1)) / 2 + ...
                     (thermalExpansionFRP - thermalExpansionSubstrate) * deltaT) * ...
                     (ySmooth(i+1) - ySmooth(i)) / (xSmooth(i+1) - xSmooth(i)));
    else
        error('Please select the correct loading scheme: 1 for pull-pull, 2 for pull-push');
    end
end

% Plot determined bond-slip curve
figure('Name', 'Determined bond-slip curve');
plot(slip, stress, 'b-');
xlabel('Interfacial slip (m)');
ylabel('Interfacial shear stress (Pa)');
grid on;
hold off;

% Save the results to the Excel file
headers = {'Smoothed slip', 'Smoothed load', 'Calculated slip', 'Calculated shear stress'};
units = {'m', 'N', 'm', 'Pa'};
xlswrite('C:\Users\guodo\Desktop\smooth\load slip.xlsx', headers, 1, 'C1');
xlswrite('C:\Users\guodo\Desktop\smooth\load slip.xlsx', units, 1, 'C2');
xlswrite('C:\Users\guodo\Desktop\smooth\load slip.xlsx', xSmooth, 1, 'C3');
xlswrite('C:\Users\guodo\Desktop\smooth\load slip.xlsx', ySmooth, 1, 'D3');
xlswrite('C:\Users\guodo\Desktop\smooth\load slip.xlsx', slip, 1, 'E3');
xlswrite('C:\Users\guodo\Desktop\smooth\load slip.xlsx', stress, 1, 'F3');
