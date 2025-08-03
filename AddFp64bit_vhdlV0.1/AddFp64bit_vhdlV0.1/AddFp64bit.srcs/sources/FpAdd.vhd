library ieee; 
use ieee.std_logic_1164.all; 
use ieee.numeric_std.all;

entity AddFp64bit is 
	port(
		Reset, Clock, 	WriteEnable, BufferSel: 	in std_logic;
		WriteAddress: 	in std_logic_vector (9 downto 0);
		WriteData: 		in std_logic_vector (63 downto 0);
 
		ReadAddress: 	in std_logic_vector (9 downto 0);
		ReadEnable: 	in std_logic;
		
		ReadData: 		out std_logic_vector (63 downto 0);	
		DataReady: 		out std_logic;
		
		A :in std_logic_vector(5 downto 0);
		B :in std_logic_vector(5 downto 0)
  );
end AddFp64bit; 

architecture AddFp64bit_arch of AddFp64bit is
 
COMPONENT FpAddIP
  PORT (
    aclk : IN STD_LOGIC;
    s_axis_a_tvalid : IN STD_LOGIC;
    s_axis_a_tdata : IN STD_LOGIC_VECTOR(63 DOWNTO 0);
    s_axis_b_tvalid : IN STD_LOGIC;
    s_axis_b_tdata : IN STD_LOGIC_VECTOR(63 DOWNTO 0);
    m_axis_result_tvalid : OUT STD_LOGIC;
    m_axis_result_tdata : OUT STD_LOGIC_VECTOR(63 DOWNTO 0)
  );
END COMPONENT;

COMPONENT RAM1024x64
  PORT (
    clka : IN STD_LOGIC;
    wea : IN STD_LOGIC_VECTOR(0 DOWNTO 0);
    addra : IN STD_LOGIC_VECTOR(9 DOWNTO 0);
    dina : IN STD_LOGIC_VECTOR(63 DOWNTO 0);
    clkb : IN STD_LOGIC;
    enb : IN STD_LOGIC;
    addrb : IN STD_LOGIC_VECTOR(9 DOWNTO 0);
    doutb : OUT STD_LOGIC_VECTOR(63 DOWNTO 0)	
  );
END COMPONENT;
type def_mode is (Start, RAM1Wr, RAM2Wr, RAMRead, RAM3Wr, Finish);	   			
signal CurState: def_mode;
signal NxtState: def_mode;
signal AddOutIpFlag: std_logic;
signal iReadEnable12: std_logic;
signal iCountReset,  iCountEnable , AddInIpEnable : std_logic;
signal iWriteEnable1, iWriteEnable2, iWriteEnable3: std_logic_vector(0 downto 0);
signal iReadData1, iReadData2: std_logic_vector (63 downto 0);
signal iWriteData3,OutAddData: std_logic_vector(63 downto 0);
signal iCount12,iCount3: unsigned(9 downto 0); 
signal AB: unsigned(11 downto 0)	     :=(others=>'0');
begin	
	FpAddIPu: FpAddIP 
		PORT MAP (
			aclk => Clock,
			s_axis_a_tvalid => AddInIpEnable,
			s_axis_a_tdata  => iReadData1,
			s_axis_b_tvalid => AddInIpEnable,
			s_axis_b_tdata  => iReadData2,
			m_axis_result_tvalid => AddOutIpFlag,
			m_axis_result_tdata  => iWriteData3
		);
		
	RAM1024x64u1 : RAM1024x64
		PORT MAP (
			clka  	=> Clock,
			wea   	=> iWriteEnable1,
			addra 	=> WriteAddress,
			dina  	=> WriteData,
			clkb 	=> Clock,
			enb		=> iReadEnable12,
			addrb 	=> std_logic_vector(iCount12),
			doutb 	=> iReadData1
		);
		
	RAM1024x64u2 : RAM1024x64
		PORT MAP (
			clka  	=> Clock,
			wea   	=> iWriteEnable2,
			addra 	=> WriteAddress,
			dina  	=> WriteData,
			clkb 	=> Clock,
			enb		=> iReadEnable12,
			addrb 	=> std_logic_vector(iCount12),
			doutb 	=> iReadData2
		);	

	RAM1024x64u3 : RAM1024x64
		PORT MAP (
			clka 	=> Clock,
			wea 	=> iWriteEnable3,
			addra 	=> std_logic_vector(iCount3),
			dina 	=> iWriteData3,
			clkb 	=> Clock,
			enb 	=> ReadEnable,
			addrb 	=> ReadAddress,
			doutb 	=> ReadData
		);


		
 	process (Clock)
	begin
		if rising_edge (Clock) then    
			if Reset = '1' then
				iCount3 <= (others=>'0');
			end if;
						
			if iWriteEnable3(0) = '0' then       
				iCount3 <= (others=>'0');
			elsif iWriteEnable3(0) = '1'  then			
				iCount3 <= iCount3 + 1;
			end if;			
			
		end if;
	end process;	

 	process (Clock)
	begin
		if rising_edge (Clock) then    
			if Reset = '1' then
				CurState <= Start;
			else
				CurState <= NxtState;
			end if;					
		end if;
		end process;
		
 	process (Clock)
	begin
		if rising_edge (Clock) then    
			if Reset = '1' then
				iCount12  <= (others=>'0');
			end if;
			
			if iCountReset = '1' then       
				iCount12 <= (others=>'0');
			elsif iCountEnable = '1' then
				iCount12 <= iCount12 + 1;
			end if;			
		end if;
		end process;
			
	process (CurState, WriteEnable, BufferSel, iCount12)
	begin
		iCountReset  <= '0';
		iCountEnable <= '1'; 		
		iReadEnable12 <= '0'; 
		iWriteEnable3(0) <= '0';				
		DataReady   <= '0';
		AddInIpEnable <= '0';


		case CurState is
			when Start =>
				if (WriteEnable = '1' and BufferSel = '1') then
					NxtState <= RAM1Wr;
				else
					iCountReset <= '1';
					NxtState <= Start;
				end if;
			when RAM1Wr =>
				if iCount12 >= AB(9 downto 0) then    --1023
					iCountReset <= '1';				
					NxtState <= RAM2Wr;
 				else
					NxtState <= RAM1Wr;
				end if;
			when RAM2Wr =>
				if iCount12 >= AB(9 downto 0) then
					iCountReset <= '1';
					NxtState <= RAMRead;
				
 				else
					NxtState <= RAM2Wr;
				end if;
			when RAMRead =>
				iReadEnable12 <= '1';
				AddInIpEnable   <= '1';
				iWriteEnable3(0)<=AddOutIpFlag;
				--iCountEnable  <= '1';
				if iCount12 >= AB(9 downto 0) then
					NxtState   <=RAM3Wr;
					--iCountReset <= '1';
				else
					NxtState <= RAMRead;
				end if;
			when RAM3Wr =>
				iWriteEnable3(0)<=AddOutIpFlag;
					if AB(9 downto 0) ="1111111111" then
						if iCount3 = AB(9 downto 0) then
							iCountReset <= '1';
							NxtState <= Finish;
						else
							AddInIpEnable   <= '1';
							NxtState <= RAM3Wr;
						end if;	
					elsif AB(9 downto 0) <"1111111111" then
						if iCount3 > AB(9 downto 0) then
							iCountReset <= '1';
							NxtState <= Finish;
						else
							AddInIpEnable   <= '1';
							NxtState <= RAM3Wr;
						end if;	
					end if;		
			when Finish =>
				DataReady <= '1';
				NxtState <= Start;			
		
		end case;
	end process;
	
	AB<= unsigned(A)*unsigned(B)-1;
	iWriteEnable1(0) <= WriteEnable and BufferSel;
	iWriteEnable2(0) <= WriteEnable and (not BufferSel);
	
end AddFp64bit_arch;