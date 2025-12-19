import "../.acton/emulation/network"
import "../.acton/testing/expect"
import "../.acton/testing/transaction_expect"

import "wrappers/NftCollectionContract"
import "wrappers/NftItemContract"
import "../.acton/io"
import "../contracts/messages"
import "../contracts/types"
import "../.acton/build/build"

struct Royalty {
    numerator: int,
    denominator: int,
    royaltyAddress: address
}


get fun `test report royalty params`() {
    val (nftCollection, deployer, royaltyParams) = setupTest();
    val randomTreasury = net.treasury("random treasury");
    val queryId = 42;
    val result = nftCollection.sendRequestRoyaltyParams(
        randomTreasury.address,
        queryId,
        {
            value: ton("0.05"),
        }
    );

    expect(result).toHaveSuccessfulTx<RequestRoyaltyParams>({
        from: randomTreasury.address,
        to: nftCollection.address,
    });

    expect(result).toHaveTx<ResponseRoyaltyParams>({
        from: nftCollection.address,
        to: randomTreasury.address,
        bounce: false,
        body: ResponseRoyaltyParams {
            queryId: queryId,
            royaltyParams: royaltyParams
        }.toCell()
    });
}

fun should_not_allow_any_other_opcode_not_from_owner(opcode: int) {
    val randomTreasury = net.treasury("random-treasury");

    val (nftCollection, deployer, royaltyParams) = setupTest();

    val result = nftCollection.sendAny(
        randomTreasury.address,
        beginCell().storeUint(opcode, 32).storeUint(42, 64).endCell(),
        {
            value: ton("0.05"),
        }
    );

    val exitCode = opcode == 0x042 ? 0xFFFF : 401;

    expect(result).toHaveTx({
        from: randomTreasury.address,
        to: nftCollection.address,
        // TODO op: opcode,
        // TODO success: false,
        // exitCode: 401,       // this changed against FunC: on invalid opcode, we always return 0xFFFF
        exit_code: exitCode,
    });
}

get fun `test should not allow any other opcode not from owner`() {
    should_not_allow_any_other_opcode_not_from_owner(1);
    should_not_allow_any_other_opcode_not_from_owner(2);
    should_not_allow_any_other_opcode_not_from_owner(3);
    should_not_allow_any_other_opcode_not_from_owner(0x42);
}

fun nftFixture(nftCollection: NftCollectionContract, nftOwnerAddress: address) {
    val deployer = net.treasury("deployer");
    val nextItemIndex = nftCollection.get_collection_data().nextItemIndex;
    val nftDeployResult = nftCollection.sendDeployNft(
        deployer.address,
        0,
        nextItemIndex,
        ton("0.02"),
        {
            ownerAddress: nftOwnerAddress,
            content: createEmptyCell() as Cell<SnakeString>,
        },
        {
            value: ton("0.05"),
            bounce: true,
        }
    );

    expect(nftDeployResult).toHaveSuccessfulTx({
        from: deployer.address,
        to: nftCollection.address,
    });

    val nftAddress = nftCollection.get_nft_address_by_index(nextItemIndex);

    expect(nftDeployResult).toHaveSuccessfulDeploy({
        from: nftCollection.address,
        to: nftAddress,
    });

    return NftItemContract.fromAddress(nftAddress);
}

/// Initializes the test environment, creating a fresh instance of the contract.
/// Returns the contract wrapper and two treasury accounts (`deployer` and `not_deployer`).
fun setupTest() {
    val deployer = net.treasury("deployer");

    val royaltyParams = RoyaltyParams {
        numerator: 16,
        denominator: 2,
        royaltyAddress: net.randomAddress(),
    };

    // Initialize and deploy the contract with default values
    val nftCollection = NftCollectionContract.fromStorage({
        adminAddress: deployer.address,
        nextItemIndex: 0,
        content: CollectionContent {
            collectionMetadata: createEmptyCell(),
            commonContent: createEmptySlice().toCell()
        }.toCell(),
        nftItemCode: build("nft-item"),
        royaltyParams: royaltyParams.toCell(),
    });

    val deployRes = nftCollection.deploy(deployer.address, {
        value: ton("0.05"),
        bounce: false
    });

    expect(deployRes).toHaveSuccessfulDeploy({
        to: nftCollection.address,
    });

    return (nftCollection, deployer, royaltyParams)
}
