export const repoUrl = (githubRepo: string) =>
  `https://github.com/${githubRepo.replace(/^git@github\.com:|^https:\/\/github\.com\//, "").replace(/\.git$/, "")}`;
