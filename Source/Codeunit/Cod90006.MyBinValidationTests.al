codeunit 90006 "My Bin Validation Tests"
{
    // Automated tests for the bin rules in "My Bin Validation Mgt".
    // Each test creates its own data with unique codes. Test codeunits run with an automatic rollback.
    Subtype = Test;

    var
        Location: Code[10];

    [Test]
    procedure ValidBinWithMatchingClass_NoError()
    var
        BinValidationMgt: Codeunit "My Bin Validation Mgt";
    begin
        Initialize();
        CreateItem('T-ITEM-OK', 'FRIDGE');
        CreateBin('B-OK', false, 'FRIDGE');

        BinValidationMgt.ValidateBinForReceipt(Location, 'B-OK', 'T-ITEM-OK');
    end;

    [Test]
    procedure BlankBin_NoError()
    var
        BinValidationMgt: Codeunit "My Bin Validation Mgt";
    begin
        Initialize();
        CreateItem('T-ITEM-BLANK', 'FRIDGE');

        BinValidationMgt.ValidateBinForReceipt(Location, '', 'T-ITEM-BLANK');
    end;

    [Test]
    procedure UnknownBin_ErrorShown()
    var
        BinValidationMgt: Codeunit "My Bin Validation Mgt";
    begin
        Initialize();
        CreateItem('T-ITEM-UNK', 'FRIDGE');

        asserterror BinValidationMgt.ValidateBinForReceipt(Location, 'B-MISSING', 'T-ITEM-UNK');
        AssertErrorContains('does not exist');
    end;

    [Test]
    procedure BlockedBin_ErrorShown()
    var
        BinValidationMgt: Codeunit "My Bin Validation Mgt";
    begin
        Initialize();
        CreateItem('T-ITEM-BLK', 'FRIDGE');
        CreateBin('B-BLOCKED', true, 'FRIDGE');

        asserterror BinValidationMgt.ValidateBinForReceipt(Location, 'B-BLOCKED', 'T-ITEM-BLK');
        AssertErrorContains('blocked for inbound movement');
    end;

    [Test]
    procedure WarehouseClassMismatch_ErrorShown()
    var
        BinValidationMgt: Codeunit "My Bin Validation Mgt";
    begin
        Initialize();
        CreateItem('T-ITEM-MIS', 'FROZEN');
        CreateBin('B-AMBIENT', false, 'AMBIENT');

        asserterror BinValidationMgt.ValidateBinForReceipt(Location, 'B-AMBIENT', 'T-ITEM-MIS');
        AssertErrorContains('has warehouse class');
    end;

    [Test]
    procedure PartialReceipt_SecondRegistrationInvalidBin_ErrorShown()
    var
        BinValidationMgt: Codeunit "My Bin Validation Mgt";
    begin
        // Simulates a partial receipt: the first registration goes to a good bin,
        // the second registration (the rest of the line) goes to a blocked bin.
        Initialize();
        CreateItem('T-ITEM-PART', 'FRIDGE');
        CreateBin('B-GOOD', false, 'FRIDGE');
        CreateBin('B-BAD', true, 'FRIDGE');

        BinValidationMgt.ValidateBinForReceipt(Location, 'B-GOOD', 'T-ITEM-PART');

        asserterror BinValidationMgt.ValidateBinForReceipt(Location, 'B-BAD', 'T-ITEM-PART');
        AssertErrorContains('blocked for inbound movement');
    end;

    local procedure Initialize()
    begin
        Location := 'TST-LOC';
        ClearLastError();
    end;

    local procedure CreateItem(_ItemNo: Code[20]; _WhseClassCode: Code[10])
    var
        Item: Record Item;
    begin
        Item.Init();
        Item."No." := _ItemNo;
        Item."Warehouse Class Code" := _WhseClassCode;
        Item.Insert(false);
    end;

    local procedure CreateBin(_BinCode: Code[20]; _Blocked: Boolean; _WhseClassCode: Code[10])
    var
        Bin: Record Bin;
    begin
        Bin.Init();
        Bin."Location Code" := Location;
        Bin.Code := _BinCode;
        if _Blocked then
            Bin."Block Movement" := Bin."Block Movement"::All;
        Bin."Warehouse Class Code" := _WhseClassCode;
        Bin.Insert(false);
    end;

    local procedure AssertErrorContains(_ExpectedFragment: Text)
    begin
        if StrPos(GetLastErrorText(), _ExpectedFragment) = 0 then
            Error('Expected error containing "%1" but got "%2".', _ExpectedFragment, GetLastErrorText());
    end;
}
