alter table battles drop constraint battles_jurors_check;

alter table battles
  add constraint battles_jurors_count_check
  check (cardinality(jurors) = 0 or cardinality(jurors) between 2 and 3);
