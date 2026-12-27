local _, ns = ...

-- Manually reviewed excerpts from Show and tell, stripped of personal
-- settings. Unapproved contributions are for local evaluation only.
ns.Community.entries = {
    { discussion = 18, author = "StephanRosin", key = "CONSOLE", name = "Console",
      code =
        "1;gBC#4eedb000;gBO#4eedb0ff;gBP3;gBS1;gBT'FUF Swiss;gBV1;gBY1;gCR0;gFF'IBM Plex Mono;gFO2;gKS30;gKX-3;gKY-7;gMA193;gNB0;" ..
        "gSA16;gSE0;gSZ9;gVA70;gVG3;gVZ40;gXT11;pCB1;pCH25;pCV1;pCX-4;pDB40;pDX-1;pDY-15;pEA4;pFA79;pH67;pHE1;pHP68;pHS25;pHX-18;" ..
        "pJE1;pJK1;pJL71;pJN8;pKE4;pKF4;pKG-102;pKI1;pKJ7;pKK#ffffffff;pKL3;pKO-1;pKV2;pKW'MM: Glass;pKX0;pMB1;pMN0;pMQ-440;" ..
        "pMR-112;pMT1;pNR4;pNT2;pOB1;pPP25;pQB5;pRS16;pTB0;pTO3;pTP30;pTS0;pVB1;pVO50;pVQ3;pVR-616;pVS-112;pVV2;pVW0;pW300;pWH0;" ..
        "pWT0;pZS21;pZX49;pZY-1;tBL'1283391;tCH25;tDB31;tDJ2;tEU4;tH67;tHE1;tHS28;tJJ3;tJK1;tJN8;tKX0;tLV2;tMZ49;tNR4;tNT2;tOB1;" ..
        "tOV0;tPN1;tW300;tXD8;tXS13;tY-221;oX488;oY-320;zE1;eCA1;eCE1;eTR7;eUR7;eW115;eY-328;aE1;aIH0;aX-704;aY-256;fNR4;fX520;" ..
        "fY232;uE1;yDB28;yDD3;yDE0;yDF5;yDG1;yDH1;yDN8;yDO4;yDS17;yDV1;yDX1;yDY2;yFL9;yFS10;yGM1;yGS17;yH92;yHP17;yIS24;yJB28;" ..
        "yJF5;yJG1;yJL8;yJO5;yJP1;yJR3;yJS22;yJX0;yJY-39;yKS21;yLD1;yLE2;yLG1;yLK7;yLX-6;yNR1;yNT2;yOB1;yOH-7;yOR2;yPB1;yPF8;" ..
        "yPG3;yPH22;yPK-36;yPO2;yPP7;yPU17;yPV2;yPW88;yPX-6;yPY-4;yQQ1;ySR1;yTJ6;yTL1;yTM6;yTP26;yTR1;yTV9;yUC6;yUL1;yUR1;yW88;" ..
        "yX0;yY-264;yYA1;yYC2;yYH22;yYS4;yYW88;yYX0;yYY-5;yZE3;yZH11;yZP2;yZT1;yZU11;bBG23;bX528;bY48" },
    { discussion = 18, author = "StephanRosin", key = "CONSOLE_RAID", name = "Console Raid",
      raid = true,
      code =
        "3;dCB1;dCH63;dCW135;dDF2;dDP4;dDQ10;dGL1;dGX-608;dGY224;dKC#07ff1bff;dKS'139,6074,6075,6076,6077,6078,10927,10928,10929;" ..
        "dKZ12;dNF15;dPB0;dQL1;dQX-880;dQY-56;dSF12;dSL3;dVC#fcffebff;dVS'17,592,600,3747,6065,6066,10898,10899,10900,10901;" ..
        "dVZ11;dX-1181;dY137;dZL1;dZX-720;dZY208;aCB1;aCH63;aCW135;aDF2;aDP4;aDQ10;aGL1;aGX-608;aGY224;aJZ15;aK12;aKC#07ff1bff;" ..
        "aKS'139,6074,6075,6076,6077,6078,10927,10928,10929;aKZ15;aNF15;aPB0;aQL1;aQX-872;aQY232;aSF12;aSL3;aT12;aTC#ffad35ff;" ..
        "aTO0;aTS'401859,1240826,1240827;aTZ15;aU12;aUC#ffe77fff;aUO0;aUZ15;aV12;aVC#fcffebff;" ..
        "aVS'17,592,600,3747,6065,6066,10898,10899,10900,10901;aVZ15;aX-1176;aY216;aZL1;aZX-720;aZY208;bBT1;bCH44;bCW104;bDR1;" ..
        "bDS10;bDT1;bIZ15;bJZ15;bK12;bKC#07ff1bff;bKS'139,6074,6075,6076,6077,6078,10927,10928,10929;bKZ15;bPB0;bQX-1176;bQY184;" ..
        "bT12;bTC#ffad35ff;bTO0;bTS'401859,1240826,1240827;bTZ15;bU12;bUC#ffe77fff;bUO0;bUZ15;bV12;bVC#fcffebff;" ..
        "bVS'17,592,600,3747,6065,6066,10898,10899,10900,10901;bVZ15;bX-1177;bY120;bYB0;cBL4;cBT1;cCB1;cCH34;cCL10;" ..
        "cCO'PRIEST,DRUID,SHAMAN;cCS3;cCW82;cDK2;cDR1;cGB3;cHQ#731414ff;cHZ1;cJZ15;cK12;cKC#07ff1bff;" ..
        "cKS'139,6074,6075,6076,6077,6078,10927,10928,10929;cKZ15;cPB0;cQS0;cQX-592;cQY64;cT12;cTC#ffad35ff;" ..
        "cTS'401859,1240826,1240827;cTX'Blizzard Raid Bar;cTZ15;cU12;cUC#ffe77fff;cUO0;cUZ15;cV12;cVC#fcffebff;" ..
        "cVS'17,592,600,3747,6065,6066,10898,10899,10900,10901;cVZ15;cX-1176;cY176" },
    { discussion = 12, author = "StephanRosin", key = "PRIEST", name = "Priest Classic",
      class = "PRIEST",
      code =
        "1;gBS2;gBY3;gKS30;gKX-3;gKY-7;gMA9;gSA16;gSZ9;gVA70;gVG3;gVZ40;gXT1;pBU0;pCH25;pCR10;pCV1;pCX-4;pDB40;pDX-1;pDY-15;" ..
        "pEA4;pFA79;pGU1;pH67;pHE1;pHP68;pHS25;pHX-18;pJE1;pJK1;pJL71;pJN8;pKE4;pKF4;pKG-102;pKI1;pKJ7;pKK#ffffffff;pKL3;pKO-1;" ..
        "pKV2;pKW'MM: Glass;pKX0;pMB1;pMN0;pMQ-424;pMR-56;pMT1;pNR4;pNT2;pOB1;pPP25;pQB5;pRS16;pSZ1;pTB1;pTO3;pTP30;pTS0;pVB1;" ..
        "pVO50;pVQ3;pVR-280;pVS-104;pVV2;pVW0;pW300;pWH0;pWT0;pZS21;pZX49;pZY-1;tBL'1283391;tCR10;tDB31;tDJ2;tEU4;tHE1;tHS28;" ..
        "tJJ3;tJK1;tJN8;tKX0;tLV2;tMZ49;tNR4;tNT2;tOB1;tOV0;tPN1;tXD8;tXS13;oCR6;oX488;oY-320;zE1;eCA1;eCE1;eTR7;eUR7;eW115;" ..
        "eY-328;aE1;aIH0;aX-704;aY-256;fNR4;fX520;fY232;uE1;yCR10;yDB28;yDD3;yDF6;yDG1;yDH1;yDN8;yDO4;yDS17;yDV0;yDX16;yDY2;" ..
        "yGS27;yH53;yHP17;yIE1;yIS31;yJB28;yJF1;yJG2;yJL8;yJO3;yJP1;yJS22;yJX-18;yLG1;yLX37;yNR4;yNT2;yOB1;yOH-7;yPB2;yPG3;" ..
        "yPH22;yPM2;yPP7;yPU17;yPV2;yPW200;yPX-6;yPY-4;ySR1;yTJ6;yTP26;yW198;yX-709;yY150;yYA1;yYH22;yYM0;yYX4;yYY-43;yZE3;" ..
        "yZH11;yZP2;yZT1;yZU11;bBG23;bPM2;bX528;bY46" },
    { discussion = 13, author = "Rwarren873", key = "FIVE", name = "5 Man Horizontal",
      code =
        "1;gBC#050d14eb;gBO#40e0f0e6;gBP3;gBS1;gBT'FUF Tech;gBV1;gBY1;gCR0;gFF'Space Grotesk;gFO2;gNB0;gNK1;gSE0;gTC1;gXT3;pE0;" ..
        "pHB1;pHG1;pJE1;pJZ1;pPS1;pQC1;pX-1024;pY-240;tCH18;tCX-4;tCY-160;tDA6;tDB26;tDD2;tDF1;tDN0;tDO7;tDR3;tDX-1;tDY-3;tH67;" ..
        "tHS25;tHX-18;tJA6;tJB25;tJD4;tJL71;tJX0;tJZ1;tLV1;tNA-176;tND-136;tNE80;tNF-40;tNY3;tPS1;tQC1;tRS16;tTH1;tX80;tY-112;" ..
        "oH35;oTL3;oTR6;oUR6;oW150;oX344;oY-120;zCX480;zDS14;zH35;zJC9;zJS14;zTL3;zTR6;zUR6;zW150;zX528;zY-168;eE0;eGN1;eH35;" ..
        "eHB1;eHM4;eJE1;eJH1;eJZ1;ePM2;eTL3;eTR5;eUR5;eW175;eX-1040;eY-320;aX-1048;aY-384;fX-448;fY-48;uX-472;uY-96;yEE1;yGS30;" ..
        "yH60;yHB1;yHE1;yLG1;yLQ1;yOR2;yPB1;yPD3;yPG10;yPM2;yPV1;yQC1;ySO1;ySP1;ySR1;yW210;yX144;yY-256;yYA1;yYS4;bX944;bY128" },
    { discussion = 17, author = "bpro30", key = "SOLO", name = "Bobbydigital Solo",
      code =
        "1;gFS19;gHM1;pBT'Minimalist;pBV0;pCA0;pCE0;pCL0;pCP2;pCR0;pDE0;pFF'Expressway;pFO3;pFS20;pH45;pHE0;pHP28;pHT0;pJH0;" ..
        "pLV2;pNC3;pNR1;pNT3;pPM4;pPP15;pQH99;pQZ85;pSN0;pTB0;pTC1;pTH0;pTP1;pUA-11;pW281;pX-386;pY-254;tAZ0;tBT'Minimalist;" ..
        "tBV0;tCA0;tCE0;tCH18;tCL0;tCP2;tCR0;tCX-4;tCY-160;tDA1;tDB26;tDD2;tDF1;tDM1;tDN0;tDR3;tDX1;tDY23;tFF'Expressway;tFO3;" ..
        "tFS20;tH45;tHE0;tHP28;tHS25;tHX-18;tJB25;tJD4;tJF6;tJH0;tJN7;tJR4;tJS28;tJX0;tJY42;tNC3;tNR1;tNT3;tPM4;tPN0;tPP15;" ..
        "tQH99;tQZ80;tRS16;tSN0;tTC1;tTP1;tUA-11;tW281;tX386;tY-254;oBT'BantoBar;oBV0;oCE0;oCH18;oCL0;oCP2;oCX-4;oCY-160;oDA4;" ..
        "oDB26;oDC24;oDF7;oDH1;oDO1;oDS18;oDX-1;oDY-3;oFF'Expressway;oFO3;oFS20;oH26;oHP28;oHS25;oHX-18;oJA1;oJB25;oJC24;oJD4;" ..
        "oJK1;oJL71;oJN8;oJS18;oJY3;oKX0;oLV2;oNC3;oNT3;oOB1;oPP0;oPS2;oQH99;oTC1;oTL1;oTP1;oTR7;oUA-12;oUJ-1;oW252;oX0;oY-350;" ..
        "eBT'BantoBar;eBV0;eCH18;eCP2;eCX-4;eCY-160;eDA4;eDB26;eDC24;eDE0;eDF7;eDH1;eDO1;eDS18;eDX-1;eDY-3;eFF'Expressway;eFO3;" ..
        "eFS20;eGF2;eH26;eHP28;eJA1;eJB25;eJC24;eJD4;eJK1;eJL71;eJN8;eJS18;eJY3;eLV2;eNC3;eNT3;eOB1;ePP0;ePS2;eQH99;eSN0;eTC1;" ..
        "eTL1;eTP1;eUA-12;eUJ-1;eUR1;eW281;eX-387;eY-344;aX-608;aY-240;fE0;fY100;yBT'Minimalist;yBV0;yCA0;yCC1;yCL0;yFS20;yFV1;" ..
        "yFZ2;yGR1;yGS0;yH67;yNM2;yNR1;yNT1;yPA0;yPL2;yPP3;yPT0;yPW143;yRE0;ySO1;ySP1;yTL1;yTM5;yTP4;yTV17;yUL1;yW220;yX-389;" ..
        "yY106;bE0" },
    { discussion = 12, author = "StephanRosin", key = "RAID", name = "Priest Raid",
      class = "PRIEST", raid = true,
      code =
        "3;dCB1;dCH63;dCW135;dDF2;dDP4;dDQ10;dGL1;dGX-608;dGY224;dKC#07ff1bff;" ..
        "dKS'139,6074,6075,6076,6077,6078,10927,10928,10929;dKZ12;dNF15;dPB0;dQL1;dQX-880;dQY-56;dSF12;dSL3;dVC#fcffebff;" ..
        "dVS'17,592,600,3747,6065,6066,10898,10899,10900,10901;dVZ11;dX-1181;dY137;dZL1;dZX-720;dZY208;aCB1;aCH63;aCW135;aDF2;" ..
        "aDP4;aDQ10;aGL1;aGX-608;aGY224;aJZ15;aK12;aKC#07ff1bff;aKS'139,6074,6075,6076,6077,6078,10927,10928,10929;aKZ15;aNF15;" ..
        "aPB0;aQL1;aQX-872;aQY232;aSF12;aSL3;aT12;aTC#ffad35ff;aTO0;aTS'401859,1240826,1240827;aTZ15;aU12;aUC#ffe77fff;aUO0;" ..
        "aUZ15;aV12;aVC#fcffebff;aVS'17,592,600,3747,6065,6066,10898,10899,10900,10901;aVZ15;aX-1176;aY216;aZL1;aZX-720;aZY208;" ..
        "bBT1;bCH44;bCW104;bDR1;bDS10;bDT1;bIZ15;bJZ15;bK12;bKC#07ff1bff;bKS'139,6074,6075,6076,6077,6078,10927,10928,10929;" ..
        "bKZ15;bPB0;bQX-1176;bQY184;bT12;bTC#ffad35ff;bTO0;bTS'401859,1240826,1240827;bTZ15;bU12;bUC#ffe77fff;bUO0;bUZ15;bV12;" ..
        "bVC#fcffebff;bVS'17,592,600,3747,6065,6066,10898,10899,10900,10901;bVZ15;bX-1177;bY120;bYB0;cBL4;cBT1;cCB1;cCH34;" ..
        "cCL10;cCO'PRIEST,DRUID,SHAMAN;cCS3;cCW82;cDK2;cDR1;cGB3;cHQ#731414ff;cHZ1;cJZ15;cK12;cKC#07ff1bff;" ..
        "cKS'139,6074,6075,6076,6077,6078,10927,10928,10929;cKZ15;cPB0;cQS0;cQX-592;cQY64;cT12;cTC#ffad35ff;" ..
        "cTS'401859,1240826,1240827;cTX'Blizzard Raid Bar;cTZ15;cU12;cUC#ffe77fff;cUO0;cUZ15;cV12;cVC#fcffebff;" ..
        "cVS'17,592,600,3747,6065,6066,10898,10899,10900,10901;cVZ15;cX-1176;cY176" },
}

-- Forever Tracker imports v1 (local only)
