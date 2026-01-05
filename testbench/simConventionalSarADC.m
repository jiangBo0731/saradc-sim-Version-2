addpath(genpath('../'));

%% simulation preparation
clear
close all
clc
format long g

%% load simulation configuration and parameters
p = configDynamicTest;

%% generate samples
samples = samplesGenFreqCtrl( p );
%samples = samplesGenRamp( p ); %INLD/DNL test

%% generate dac
capArray = synthesizeCapArray(p);

%% allocate storage for simulation data
conversionResult = nan( p.fftLen, 1 ); 


%% run simulation
for iSample = 1 : p.fftLen
  sample = samples.data( iSample );
  SarLogicData = synthsizeSarLogic(sample, p, capArray);
  conversionResult( iSample ) = binaryToDecimal(SarLogicData,p);
end

%% process simulation data
adc = sarAdcFft(conversionResult, p);
% adcDynamicPerformanceMetrics = processAdcData(p, samples, conversionResult);

%% plot simulation results
plotSarFft(adc, 1, 'bin');
%plotSarFft(adc, 2, 'den');
%plotSarFft(adc, 3, 'hz');
% plotAdcDynamicSimulationResult(p, adcDynamicPerformanceMetrics);

%% export plots

%exportgraphics(obj, filename);
