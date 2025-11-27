import { HardhatRuntimeEnvironment } from "hardhat/types";
import { DeployFunction } from "hardhat-deploy/types";
import { Contract } from "ethers";

/**
 * Deploys a contract named "Vendor" using the deployer account and
 * wires it to the already deployed YourToken contract.
 */
const deployVendor: DeployFunction = async function (hre: HardhatRuntimeEnvironment) {
  const { getNamedAccounts, deployments, ethers } = hre;
  const { deploy, log } = deployments;

  // 1. Get the deployer account
  const { deployer } = await getNamedAccounts();

  // 2. Get the already deployed YourToken contract
  const yourToken = await ethers.getContract<Contract>("YourToken", deployer);
  const yourTokenAddress = await yourToken.getAddress();

  // 3. Deploy Vendor with the token address as constructor arg
  const vendorDeployment = await deploy("Vendor", {
    from: deployer,
    args: [yourTokenAddress], // constructor(address tokenAddress)
    log: true,
    autoMine: true, // speeds up local dev
  });

  const vendorAddress = vendorDeployment.address;
  log(`Vendor at ${vendorAddress} (newlyDeployed: ${vendorDeployment.newlyDeployed})`);

  // 🟢 Only run the funding + ownership transfer ONCE per network
  if (vendorDeployment.newlyDeployed) {
    log("Funding Vendor with 1000 tokens and transferring ownership...");

    // 4. Transfer 1000 tokens from deployer to Vendor
    //    (YourToken constructor should have minted 1000 * 10^18 to the deployer)
    const transferTx = await yourToken.transfer(
      vendorAddress,
      ethers.parseEther("1000"), // 1000 tokens with 18 decimals
    );
    await transferTx.wait();
    log("Transferred 1000 tokens to Vendor");

    // 5. Transfer Vendor ownership to your frontend wallet address
    //    (replace the address string below with your actual frontend address)
    const vendor = await ethers.getContract<Contract>("Vendor", deployer);
    const ownershipTx = await vendor.transferOwnership("0x6F3ccCaAaDa2192f12486B113EaFcbFBaf049e4f");
    await ownershipTx.wait();
    log("Transferred Vendor ownership to your frontend address");
  } else {
    log("Vendor already deployed on this network, skipping funding & ownership transfer.");
  }
};

export default deployVendor;

// Tags are useful if you have multiple deploy files and only want to run one of them.
// e.g. yarn deploy --tags Vendor
deployVendor.tags = ["Vendor"];
