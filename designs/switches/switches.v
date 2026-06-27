module switches
(
  input SWITCH1,
  input SWITCH2,
  input SWITCH3,
  input SWITCH4,
  output LED1,
  output LED2,
  output LED3,
  output LED4,
);

  assign LED1 = SWITCH1;
  assign LED2 = SWITCH2;
  assign LED3 = SWITCH3;
  assign LED4 = SWITCH4;

endmodule